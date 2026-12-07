;;; emacs-cpp-review-test.el --- An agent's review as Flymake diagnostics  -*- lexical-binding: t; -*-

;;; Commentary:

;; Tests in the shipped profile (D-224, DESIGN 12.2).  The agent is a fake program, a
;; shell script that records its arguments, working directory and standard input and
;; prints a canned answer with a chosen exit status; no network.  A temporary git
;; repository has one committed file and a change to it, so `git diff HEAD' is not
;; empty.  The real program's run on this repository is in journal 0153.

;;; Code:

(require 'ert)
(require 'cl-lib)
;; Before the tests bind its variables: the module no longer loads it.
(require 'flymake)
(require 'init-test)

(defconst emacs-cpp-review-test--source
  "int f(int *p)\n{\n  return *p + 1;\n}\n\nint g(int n)\n{\n  return n / 0;\n}\n"
  "The changed file's text; line 3 and line 8 are the findings' anchors.")

(defmacro emacs-cpp-review-test--with-repo (&rest body)
  "Run BODY with `root' a git work tree with a change, and `fake' the agent's dir.
The fake agent prints `fake'/stdout and exits with `fake'/status."
  (declare (indent 0))
  `(let* ((root (file-name-as-directory
                 (file-truename (make-temp-file "emacs-cpp-review" t))))
          (fake (file-name-as-directory (make-temp-file "emacs-cpp-review-fake" t)))
          (default-directory root)
          (emacs-cpp-review-program (expand-file-name "claude" fake))
          (emacs-cpp-review-model nil)
          (flymake-list-only-diagnostics nil)
          (emacs-cpp-review--listed (make-hash-table :test #'equal))
          (emacs-cpp-review--findings (make-hash-table :test #'equal))
          (emacs-cpp-review--process nil))
     (unwind-protect
         (progn
           (write-region
            (format "#!/bin/sh\ndir=%s\nprintf '%%s\\n' \"$@\" > \"$dir/args\"\npwd > \"$dir/pwd\"\ncat > \"$dir/stdin\"\ncat \"$dir/stdout\"\nexit \"$(cat \"$dir/status\")\"\n"
                    (shell-quote-argument (directory-file-name fake)))
            nil emacs-cpp-review-program)
           (set-file-modes emacs-cpp-review-program #o755)
           (write-region "0\n" nil (expand-file-name "status" fake))
           (make-directory (expand-file-name "src" root))
           (write-region "int f(int *p)\n{\n  return 1;\n}\n" nil
                         (expand-file-name "src/a.cc" root))
           (dolist (args '(("init" "-q") ("add" "src/a.cc")
                           ("-c" "user.name=test" "-c" "user.email=test@invalid"
                            "commit" "-q" "-m" "base")))
             (should (eql 0 (apply #'call-process "git" nil nil nil args))))
           (write-region emacs-cpp-review-test--source nil
                         (expand-file-name "src/a.cc" root))
           ,@body)
       (dolist (buffer (buffer-list))
         (when-let* ((name (buffer-file-name buffer)))
           (when (string-prefix-p root (file-truename name))
             (with-current-buffer buffer (set-buffer-modified-p nil))
             (kill-buffer buffer))))
       (delete-directory root t)
       (delete-directory fake t))))

(defun emacs-cpp-review-test--answer (fake findings &rest envelope)
  "Make the agent in FAKE answer FINDINGS (a list of alists) inside ENVELOPE.
ENVELOPE is a plist added to the answer's object; :structured_output nil
leaves the findings out."
  (let ((object (copy-sequence envelope)))
    ;; ENVELOPE's keys first: `json-serialize' keeps the first of two equal keys.
    (pcase-dolist (`(,key ,value)
                   `((:type "result") (:subtype "success") (:is_error :false)
                     (:total_cost_usd 0.25)
                     (:structured_output (:findings ,(vconcat findings)))))
      (unless (plist-member object key)
        (setq object (append object (list key value)))))
    (when (and (plist-member object :structured_output)
               (null (plist-get object :structured_output)))
      (setq object (cl-loop for (k v) on object by #'cddr
                            unless (eq k :structured_output) append (list k v))))
    (write-region (json-serialize object) nil (expand-file-name "stdout" fake))))

(defun emacs-cpp-review-test--finding (line text severity message &optional file)
  "Return a finding for FILE (src/a.cc) at LINE with anchor TEXT."
  (list :file (or file "src/a.cc") :line line :text text :severity severity
        :message message))

(defun emacs-cpp-review-test--run (&optional revision)
  "Start a review against REVISION and wait until its sentinel has run.
Return the messages the review logged in *Messages* meanwhile."
  (let* ((start (with-current-buffer (messages-buffer) (point-max)))
         (process (emacs-cpp-review revision))
         (deadline (+ (float-time) 20)))
    (while (and (eq emacs-cpp-review--process process) (< (float-time) deadline))
      (accept-process-output process 0.05))
    (should-not (eq emacs-cpp-review--process process))
    (with-current-buffer (messages-buffer)
      (buffer-substring-no-properties start (point-max)))))

(defun emacs-cpp-review-test--visit (root)
  "Visit ROOT's src/a.cc with Flymake on and only the review's backend."
  (let ((buffer (find-file-noselect (expand-file-name "src/a.cc" root))))
    (with-current-buffer buffer
      (fundamental-mode)
      (setq-local flymake-diagnostic-functions nil)
      (flymake-mode 1))
    buffer))

(defun emacs-cpp-review-test--diagnostics (buffer)
  "Return BUFFER's review diagnostics as (LINE TYPE MESSAGE), after a check."
  (with-current-buffer buffer
    (flymake-start)
    (sort (cl-loop for d in (flymake-diagnostics)
                   when (equal (flymake-diagnostic-origin d) emacs-cpp-review-origin)
                   collect (list (line-number-at-pos (flymake-diagnostic-beg d))
                                 (flymake-diagnostic-type d)
                                 (flymake-diagnostic-text d '(message))))
          (lambda (a b) (or (< (car a) (car b))
                            (and (= (car a) (car b))
                                 (string< (nth 2 a) (nth 2 b))))))))

(defun emacs-cpp-review-test--read (fake name)
  "Return the text the fake agent in FAKE recorded in NAME."
  (with-temp-buffer
    (insert-file-contents (expand-file-name name fake))
    (buffer-string)))

(ert-deftest emacs-cpp-review-command-line ()
  "D-224: read-only tools, no MCP server, the schema; the diff on stdin, in the root."
  (init-test--load)
  (should (eq (keymap-lookup emacs-cpp-code-map "R") #'emacs-cpp-review))
  (emacs-cpp-review-test--with-repo
    (emacs-cpp-review-test--answer fake nil)
    (let ((default-directory (expand-file-name "src/" root)))
      (emacs-cpp-review-test--run))
    (let ((args (split-string (emacs-cpp-review-test--read fake "args") "\n" t)))
      (should (equal (cl-subseq args 2)
                     (list "--output-format" "json"
                           "--json-schema" emacs-cpp-review--schema
                           "--tools" "Read,Grep,Glob"
                           "--permission-mode" "dontAsk"
                           "--strict-mcp-config" "--no-session-persistence")))
      (should (equal (car args) "-p"))
      (should (string-match-p "git diff HEAD" (cadr args))))
    (should (equal (file-name-as-directory
                    (file-truename (string-trim (emacs-cpp-review-test--read fake "pwd"))))
                   root))
    (let ((stdin (emacs-cpp-review-test--read fake "stdin")))
      (should (string-match-p "^diff --git a/src/a.cc b/src/a.cc" stdin))
      (should (string-match-p "^\\+  return n / 0;" stdin)))
    ;; A model, and a revision with C-u.
    (let ((emacs-cpp-review-model "sonnet"))
      (emacs-cpp-review-test--run "HEAD~0"))
    (let ((args (split-string (emacs-cpp-review-test--read fake "args") "\n" t)))
      (should (equal (last args 2) '("--model" "sonnet")))
      (should (string-match-p "git diff HEAD~0" (cadr args))))))

(ert-deftest emacs-cpp-review-findings-in-flymake ()
  "D-224: findings at their anchors, origin `claude-review', type by severity."
  (init-test--load)
  (emacs-cpp-review-test--with-repo
    (let ((buffer (emacs-cpp-review-test--visit root)))
      (emacs-cpp-review-test--answer
       fake (list (emacs-cpp-review-test--finding 3 "  return *p + 1;" "warning"
                                                  "p may be null.")
                  (emacs-cpp-review-test--finding 8 "return n / 0;" "error"
                                                  "Division by zero.")
                  ;; Its line number is wrong; its text is on line 3.
                  (emacs-cpp-review-test--finding 1 "return *p + 1;" "note"
                                                  "Anchored by text.")))
      (let ((log (emacs-cpp-review-test--run)))
        (should (string-match-p
                 "Review: 3 findings in 1 file, 0 stale, 0 outside the tree, 0.25 USD" log)))
      (should (equal (emacs-cpp-review-test--diagnostics buffer)
                     '((3 :note "Anchored by text.")
                       (3 :warning "p may be null.")
                       (8 :error "Division by zero."))))
      ;; Checked while narrowed to lines 2 - 9: still on their own lines (T-241).
      (with-current-buffer buffer
        (save-restriction
          (goto-char (point-min))
          (forward-line 1)
          (narrow-to-region (point) (progn (forward-line 8) (point)))
          (flymake-start)
          (should (equal (sort (cl-loop for d in (flymake-diagnostics)
                                        when (equal (flymake-diagnostic-origin d)
                                                    emacs-cpp-review-origin)
                                        collect (line-number-at-pos
                                                 (flymake-diagnostic-beg d) t))
                               #'<)
                         '(3 3 8)))))
      ;; Three lines inserted above: the findings follow their text.
      (with-current-buffer buffer
        (goto-char (point-min))
        (insert "// one\n// two\n// three\n"))
      (should (equal (mapcar #'car (emacs-cpp-review-test--diagnostics buffer))
                     '(6 6 11)))
      ;; Line 8's text gone: that finding is stale, not shown.
      (with-current-buffer buffer
        (goto-char (point-min))
        (search-forward "return n / 0;")
        (replace-match "return n / 2;"))
      (should (equal (mapcar #'cadr (emacs-cpp-review-test--diagnostics buffer))
                     '(:note :warning)))
      ;; Cleared: nothing left.
      (emacs-cpp-review-clear)
      (should-not (emacs-cpp-review-test--diagnostics buffer)))))

(ert-deftest emacs-cpp-review-unvisited-stale-outside ()
  "D-224: a file not visited is listed; stale and outside findings are counted."
  (init-test--load)
  (emacs-cpp-review-test--with-repo
    (emacs-cpp-review-test--answer
     fake (list (emacs-cpp-review-test--finding 8 "return n / 0;" "error" "Zero.")
                (emacs-cpp-review-test--finding 2 "no such text" "warning" "Gone.")
                (emacs-cpp-review-test--finding 1 "x" "note" "Outside." "../elsewhere.cc")
                (emacs-cpp-review-test--finding 1 "x" "note" "Missing." "src/none.cc")))
    (let ((log (emacs-cpp-review-test--run)))
      (should (string-match-p
               "Review: 1 finding in 1 file, 1 stale, 2 outside the tree" log)))
    (let* ((file (expand-file-name "src/a.cc" root))
           (key (concat file "#claude-review"))
           (listed (lambda ()
                     (mapcar (lambda (d) (list (flymake-diagnostic-origin d)
                                               (flymake-diagnostic-type d)
                                               (flymake-diagnostic-text d '(message))
                                               (flymake-diagnostic-beg d)))
                             (cdr (assoc key flymake-list-only-diagnostics))))))
      ;; Flymake's project list shows line 8, column 3: the first non-blank character.
      (should (equal (funcall listed)
                     (list (list emacs-cpp-review-origin :error "Zero." '(8 . 3)))))
      (should-not (assoc file flymake-list-only-diagnostics))
      ;; Eglot writes clangd's diagnostics of a file without a buffer under the file
      ;; name itself (eglot.el's `eglot--flymake-handle-push'): the review's stay.
      (setf (alist-get (copy-sequence file) flymake-list-only-diagnostics nil nil #'equal)
            '(clangd))
      (should (equal (cdr (assoc file flymake-list-only-diagnostics)) '(clangd)))
      (should (equal (length (funcall listed)) 1))
      (setq flymake-list-only-diagnostics
            (cl-remove file flymake-list-only-diagnostics :key #'car :test #'equal))
      (with-current-buffer emacs-cpp-review--log-buffer
        (should (string-match-p "Stale (no line has its text): src/a.cc:2: Gone."
                                (buffer-string)))
        (should (string-match-p "Outside the tree or missing: ../elsewhere.cc:1: Outside."
                                (buffer-string)))
        (should (string-match-p "Outside the tree or missing: src/none.cc:1: Missing."
                                (buffer-string))))
      ;; Visiting the file shows it through Flymake instead, and not twice.
      (let ((buffer (emacs-cpp-review-test--visit root)))
        (should (equal (emacs-cpp-review-test--diagnostics buffer)
                       '((8 :error "Zero."))))
        (should-not (funcall listed))
        ;; Flymake off: listed again; on: through the buffer again.
        (with-current-buffer buffer (flymake-mode -1))
        (should (equal (length (funcall listed)) 1))
        (with-current-buffer buffer (flymake-mode 1))
        (should-not (funcall listed))
        ;; The buffer killed: listed again, from the file's text.
        (with-current-buffer buffer
          (goto-char (point-min))
          (insert "// unsaved\n"))
        (with-current-buffer buffer (set-buffer-modified-p nil))
        (kill-buffer buffer)
        (should (equal (mapcar (lambda (d) (nth 3 d)) (funcall listed)) '((8 . 3)))))
      (emacs-cpp-review-clear)
      (should-not flymake-list-only-diagnostics))))

(ert-deftest emacs-cpp-review-deleted-file-buffer-killed ()
  "A buffer whose file was deleted can still be killed; its findings leave the list."
  (init-test--load)
  (emacs-cpp-review-test--with-repo
    (emacs-cpp-review-test--answer
     fake (list (emacs-cpp-review-test--finding 8 "return n / 0;" "error" "Zero.")))
    (emacs-cpp-review-test--run)
    (let* ((file (expand-file-name "src/a.cc" root))
           (buffer (emacs-cpp-review-test--visit root)))
      (delete-file file)
      (kill-buffer buffer)
      (should-not (buffer-live-p buffer))
      (should-not (assoc (concat file "#claude-review") flymake-list-only-diagnostics)))
    (emacs-cpp-review-clear)))

(ert-deftest emacs-cpp-review-revision-is-no-option ()
  "A revision typed with a leading `-' fails as a revision, never runs as an option."
  (init-test--load)
  (emacs-cpp-review-test--with-repo
    (emacs-cpp-review-test--answer fake nil)
    (let ((out (expand-file-name "out.txt" fake)))
      (should (string-match-p
               "git diff .* failed"
               (cadr (should-error (emacs-cpp-review (concat "--output=" out))))))
      (should-not (file-exists-p out)))))

(ert-deftest emacs-cpp-review-locate ()
  "D-224: a finding's line is the nearest line with its text, counted right."
  (init-test--load)
  (with-temp-buffer
    ;; No final newline: line 3 does not exist; `forward-line' stops on line 2.
    (insert "a\nb")
    (should (eql (emacs-cpp-review--locate 3 "b") 2))
    (should (eql (emacs-cpp-review--locate 2 " b ") 2))
    (should-not (emacs-cpp-review--locate 1 "c")))
  (with-temp-buffer
    (insert "x\ny\nx\nz\n  x\n\n")
    (should (eql (emacs-cpp-review--locate 6 "x") 5))
    (should (eql (emacs-cpp-review--locate 4 "x") 3))
    (should (eql (emacs-cpp-review--locate 1 "z") 4))
    (should (eql (emacs-cpp-review--locate 2 "") 6))
    ;; The empty line after the final newline is no line.
    (should (eql (emacs-cpp-review--locate 7 "") 6))))

(ert-deftest emacs-cpp-review-loads-without-flymake ()
  "D-224: the module alone does not load Flymake; a review or a buffer does."
  (with-temp-buffer
    (should (eql 0 (call-process (expand-file-name invocation-name invocation-directory)
                                 nil t nil "-Q" "--batch"
                                 "-L" (expand-file-name "lisp" build-packages-root)
                                 "--eval" "(require 'emacs-cpp-review)"
                                 "--eval" "(princ (format \"flymake:%s\" (featurep 'flymake)))")))
    (should (string-match-p "flymake:nil" (buffer-string)))))

(ert-deftest emacs-cpp-review-failures-are-loud ()
  "D-224: a failed run stops with an error and shows its output."
  (init-test--load)
  (emacs-cpp-review-test--with-repo
    (pcase-dolist (`(,setup ,reason)
                   `((,(lambda () (write-region "3\n" nil (expand-file-name "status" fake))
                         (write-region "boom" nil (expand-file-name "stdout" fake)))
                      "the program ended with exit 3")
                     (,(lambda () (write-region "not json" nil (expand-file-name "stdout" fake)))
                      "its output is not JSON")
                     (,(lambda () (emacs-cpp-review-test--answer
                                   fake nil :is_error t :result "Credit balance is too low"))
                      "it reported an error: Credit balance is too low")
                     (,(lambda () (emacs-cpp-review-test--answer fake nil :structured_output nil))
                      "its output holds no structured_output findings")
                     (,(lambda () (emacs-cpp-review-test--answer
                                   fake (list (emacs-cpp-review-test--finding
                                               3 "x" "fatal" "Bad severity."))))
                      "Finding 1 does not match the schema")))
      (write-region "0\n" nil (expand-file-name "status" fake))
      (funcall setup)
      (dolist (name (list emacs-cpp-review--log-buffer "*Warnings*"))
        (when (get-buffer name) (kill-buffer name)))
      (should-not (string-match-p "^Review: " (emacs-cpp-review-test--run)))
      (with-current-buffer "*Warnings*"
        (should (string-match-p (concat "emacs-cpp-review: " (regexp-quote reason))
                                (buffer-string))))
      (with-current-buffer emacs-cpp-review--log-buffer
        (should (string-match-p (concat "^Error: " (regexp-quote reason))
                                (buffer-string)))
        (should (string-match-p "^Command: .*--strict-mcp-config" (buffer-string)))))))

(ert-deftest emacs-cpp-review-refused-tools-warn ()
  "D-224: refused tool calls are a warning naming them; the findings still count."
  (init-test--load)
  (emacs-cpp-review-test--with-repo
    (emacs-cpp-review-test--answer
     fake (list (emacs-cpp-review-test--finding 3 "return *p + 1;" "warning" "Null."))
     :permission_denials (vector (list :tool_name "Read"
                                       :tool_input (list :file_path "/etc/hosts"))))
    (when (get-buffer "*Warnings*") (kill-buffer "*Warnings*"))
    (should (string-match-p "Review: 1 finding" (emacs-cpp-review-test--run)))
    (with-current-buffer "*Warnings*"
      (should (string-match-p "refused 1 tool call: Read" (buffer-string))))
    (with-current-buffer emacs-cpp-review--log-buffer
      (should (string-match-p "Refused: Read .*/etc/hosts" (buffer-string))))))

(ert-deftest emacs-cpp-review-refuses-early ()
  "D-224: no program, no changes, or no git work tree: a user error, nothing run."
  (init-test--load)
  (emacs-cpp-review-test--with-repo
    (let ((emacs-cpp-review-program (expand-file-name "no-such-claude" fake)))
      (should (string-match-p "is not on PATH"
                              (cadr (should-error (emacs-cpp-review)
                                                  :type 'user-error)))))
    (should (eql 0 (call-process "git" nil nil nil "checkout" "-q" "--" "src/a.cc")))
    (should (string-match-p "no changes against HEAD"
                            (cadr (should-error (emacs-cpp-review) :type 'user-error))))
    (should-not (file-exists-p (expand-file-name "args" fake)))
    (let ((default-directory fake))
      (should (string-match-p "is not in a git work tree"
                              (cadr (should-error (emacs-cpp-review)
                                                  :type 'user-error)))))))

(ert-deftest emacs-cpp-review-backend-after-eglot ()
  "D-224: eglot replaces a buffer's Flymake backends; the review's is added back."
  (init-test--load)
  (should (memq #'emacs-cpp-review--add-backend eglot-managed-mode-hook))
  (should (memq #'emacs-cpp-review--flymake-toggled flymake-mode-hook))
  (should (memq #'emacs-cpp-review--buffer-killed kill-buffer-hook))
  (with-temp-buffer
    ;; What eglot leaves when it manages a buffer (eglot.el's `eglot--setq-saving').
    (setq-local flymake-diagnostic-functions '(eglot-flymake-backend))
    (emacs-cpp-review--add-backend)
    (emacs-cpp-review--add-backend)
    (should (equal flymake-diagnostic-functions
                   '(eglot-flymake-backend emacs-cpp-review-flymake)))))

(provide 'emacs-cpp-review-test)
;;; emacs-cpp-review-test.el ends here
