;;; emacs-cpp-review.el --- An agent's code review as Flymake diagnostics  -*- lexical-binding: t; -*-

;;; Commentary:

;; `C-c l R' (D-224, DESIGN 12.2) hands the changes of the current git work tree
;; (`git diff HEAD', or against a revision with `C-u') to Claude Code's command-line
;; program in print mode, with read-only tools (Read, Grep, Glob), no MCP server and a
;; JSON schema for its answer.  The findings it returns are stored, and a Flymake
;; backend reports them with their own origin, `claude-review', in every buffer that
;; visits one of their files with Flymake on, eglot's included; the other files' are
;; listed through `flymake-list-only-diagnostics', under a key of their own, so `C-c l
;; e', `M-g f' and `next-error' reach all of them.  Each finding carries the text of its line as an anchor: it is placed at the
;; nearest line with that text, and counted as stale when there is none.  The backend
;; never runs the agent: a review is a paid model call, started only by the command.
;; Every failure stops the review loudly and shows `*emacs-cpp-review*'.

;;; Code:

;; Flymake loads with the first review or the first buffer that turns it on, not at
;; startup: the hooks below take functions before it is loaded.
(require 'cl-lib)
(require 'subr-x)
(require 'emacs-cpp-checks)

(defvar flymake-mode)
(defvar flymake-list-only-diagnostics)
(declare-function flymake-make-diagnostic "flymake")
(declare-function flymake-diag-region "flymake")
(declare-function flymake-start "flymake")

(defcustom emacs-cpp-review-program "claude"
  "Claude Code's command-line program, run by `emacs-cpp-review' (D-224)."
  :type 'string
  :group 'tools)

(defcustom emacs-cpp-review-model nil
  "Model `emacs-cpp-review' asks for (`--model'), or nil for the program's own."
  :type '(choice (const :tag "The program's default" nil) string)
  :group 'tools)

(defconst emacs-cpp-review-origin "claude-review"
  "Origin of the review's Flymake diagnostics (D-224).")

(defconst emacs-cpp-review--log-buffer "*emacs-cpp-review*"
  "Buffer that shows a review's command and output when it fails.")

(defconst emacs-cpp-review--schema
  (json-serialize
   '(:type "object"
     :properties
     (:findings
      (:type "array"
       :items (:type "object"
               :properties (:file (:type "string")
                            :line (:type "integer" :minimum 1)
                            :text (:type "string")
                            :severity (:type "string" :enum ["error" "warning" "note"])
                            :message (:type "string"))
               :required ["file" "line" "text" "severity" "message"]
               :additionalProperties :false)))
     :required ["findings"]
     :additionalProperties :false))
  "JSON schema of the review's answer (`--json-schema').")

(defconst emacs-cpp-review--instructions
  "You review a change to the git repository in the current directory. Standard \
input holds the output of `git diff %s`. Find the defects the change adds or makes \
worse: wrong behaviour, crashes, undefined behaviour, leaks, races, broken error \
handling, and contradictions with the code around it. Read files with the Read, Grep \
and Glob tools when you need context. Report each defect once, at the line of the \
current working tree where it is, with: file (the path relative to the repository \
root), line (1-based, in the current working tree, not in the diff), text (that \
line's exact text, copied from the file), severity (error for a defect that will \
misbehave, warning for one that may, note for a lesser problem) and message (one \
sentence: the defect and its consequence). Report nothing you are not confident of; \
an empty list is a valid answer."
  "Instructions for the agent; %s is the revision the diff is against.")

(defvar emacs-cpp-review--process nil
  "The running review's process, or nil.")

(defvar emacs-cpp-review--findings (make-hash-table :test #'equal)
  "The last review's findings: true file name -> list of plists.
Each plist has :line, :text, :type and :message.")

(defvar emacs-cpp-review--listed (make-hash-table :test #'equal)
  "Entries this module added to `flymake-list-only-diagnostics', by true file name.
Their key is the file name with \"#claude-review\" after it, never the file name
itself: eglot writes clangd's diagnostics for a file without a buffer into the
first entry whose key equals the file name, and takes that entry as clangd's
when the file is visited (eglot.el's handler of published diagnostics).  Flymake's
project list reads each diagnostic's own file, not the key.")

;;;; Running a review

(defun emacs-cpp-review--git (root &rest args)
  "Run git with ARGS in ROOT and return its output; signal an error on failure.
Git's standard error is kept apart, so a warning never reads as output."
  (let ((default-directory root)
        (stderr (make-temp-file "emacs-cpp-review-git")))
    (unwind-protect
        (with-temp-buffer
          (let ((status (apply #'call-process "git" nil (list t stderr) nil args)))
            (unless (eql status 0)
              (error "emacs-cpp-review: git %s failed (%s): %s"
                     (string-join args " ") status
                     (string-trim (with-temp-buffer
                                    (insert-file-contents stderr)
                                    (buffer-string)))))
            (buffer-string)))
      (delete-file stderr))))

(defun emacs-cpp-review--root ()
  "Return the true name of the current git work tree's root, as a directory."
  (let ((default-directory (expand-file-name default-directory)))
    (with-temp-buffer
      (unless (eql 0 (call-process "git" nil t nil "rev-parse" "--show-toplevel"))
        (user-error "emacs-cpp-review: %s is not in a git work tree" default-directory))
      (file-name-as-directory (file-truename (string-trim (buffer-string)))))))

(defun emacs-cpp-review--arguments (revision)
  "Return the program's arguments for a review against REVISION."
  (append (list "-p" (format emacs-cpp-review--instructions revision)
                "--output-format" "json"
                "--json-schema" emacs-cpp-review--schema
                "--tools" "Read,Grep,Glob"
                "--permission-mode" "dontAsk"
                "--strict-mcp-config"
                "--no-session-persistence")
          (and emacs-cpp-review-model (list "--model" emacs-cpp-review-model))))

;;;###autoload
(defun emacs-cpp-review (&optional revision)
  "Review the work tree's changes against REVISION (HEAD) by an agent (D-224).
With a prefix argument, read REVISION.  The findings become Flymake
diagnostics with origin `claude-review'; `C-c l e' lists them."
  (interactive
   (list (and current-prefix-arg
              (read-string "Review the changes since revision: " nil nil "HEAD"))))
  (require 'flymake)
  (let ((revision (if (or (null revision) (string-empty-p revision)) "HEAD" revision)))
    (when (process-live-p emacs-cpp-review--process)
      (unless (y-or-n-p "A review is running; cancel it and start another? ")
        (user-error "emacs-cpp-review: a review is running"))
      (process-put emacs-cpp-review--process 'emacs-cpp-review-cancelled t)
      (delete-process emacs-cpp-review--process))
    (let* ((program (or (executable-find emacs-cpp-review-program)
                        (user-error "emacs-cpp-review: %s"
                                    (emacs-cpp-check-claude emacs-cpp-review-program))))
           (root (emacs-cpp-review--root))
           ;; A submodule's own edits (the patches `make packages' applies) are not
           ;; the change; a moved pin still shows.
           ;; A revision typed with a leading `-' is not read as an option.
           (diff (emacs-cpp-review--git root "diff" "--no-color" "--no-ext-diff"
                                        "--ignore-submodules=dirty" "--end-of-options"
                                        revision "--"))
           (files (with-temp-buffer
                    (insert diff)
                    (how-many "^diff --git " (point-min) (point-max))))
           (command (cons program (emacs-cpp-review--arguments revision)))
           (out (generate-new-buffer " *emacs-cpp-review-out*"))
           (err (generate-new-buffer " *emacs-cpp-review-err*")))
      (when (string-empty-p (string-trim diff))
        (kill-buffer out)
        (kill-buffer err)
        (user-error "emacs-cpp-review: no changes against %s" revision))
      (let* ((default-directory root)
             ;; A pipe of its own, so killing `err' in the sentinel never asks.
             (stderr (make-pipe-process :name "emacs-cpp-review stderr" :buffer err
                                        :coding 'utf-8 :noquery t))
             (process (make-process :name "emacs-cpp-review" :buffer out
                                    :command command :connection-type 'pipe
                                    :coding 'utf-8 :noquery t :stderr stderr
                                    :sentinel #'emacs-cpp-review--sentinel)))
        (process-put process 'emacs-cpp-review
                     (list :root root :revision revision :command command
                           :out out :err err))
        (setq emacs-cpp-review--process process)
        (process-send-string process diff)
        (process-send-eof process)
        (message "Review of %d changed file%s against %s started" files
                 (if (= files 1) "" "s") revision)
        process))))

(defun emacs-cpp-review--sentinel (process _event)
  "Finish PROCESS's review once it has exited.
A failure is an error in `*Warnings*' next to the log buffer: an error
signalled from a sentinel is only a line in the echo area (and ends a batch
Emacs)."
  (unless (process-live-p process)
    (let ((info (process-get process 'emacs-cpp-review)))
      (when (eq process emacs-cpp-review--process)
        (setq emacs-cpp-review--process nil))
      (unwind-protect
          (if (process-get process 'emacs-cpp-review-cancelled)
              (message "Review cancelled")
            (condition-case err
                (emacs-cpp-review--finish process info)
              (error (display-warning 'emacs-cpp-review (error-message-string err)
                                      :error))))
        (kill-buffer (plist-get info :out))
        (kill-buffer (plist-get info :err))))))

(defun emacs-cpp-review--log (info &optional status reason lines)
  "Write INFO's command, STATUS, REASON, LINES and output to the log buffer.
Return the buffer."
  (let ((stdout (with-current-buffer (plist-get info :out) (buffer-string)))
        (stderr (with-current-buffer (plist-get info :err) (buffer-string))))
    (with-current-buffer (get-buffer-create emacs-cpp-review--log-buffer)
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert (format "Review of %s against %s\n" (plist-get info :root)
                        (plist-get info :revision))
                (format "Command: %s\n"
                        (mapconcat #'shell-quote-argument (plist-get info :command) " "))
                (if status (format "Exit status: %s\n" status) "")
                (if reason (format "Error: %s\n" reason) "")
                (mapconcat (lambda (line) (concat line "\n")) lines "")
                "\n--- stderr ---\n" stderr
                "\n--- stdout ---\n" stdout "\n"))
      (special-mode)
      (current-buffer))))

(defun emacs-cpp-review--fail (info status reason)
  "Show the log of INFO's review with STATUS and REASON, then signal an error."
  (display-buffer (emacs-cpp-review--log info status reason))
  (error "emacs-cpp-review: %s; see %s" reason emacs-cpp-review--log-buffer))

(defun emacs-cpp-review--finish (process info)
  "Read the answer of PROCESS's review (INFO) and store its findings."
  (let ((status (process-exit-status process))
        envelope structured)
    (unless (and (eq (process-status process) 'exit) (eql status 0))
      (emacs-cpp-review--fail info status
                              (format "the program ended with %s %s"
                                      (process-status process) status)))
    (setq envelope
          (condition-case nil
              (json-parse-string (with-current-buffer (plist-get info :out)
                                   (buffer-string))
                                 :object-type 'alist :array-type 'list
                                 :null-object nil :false-object nil)
            (json-error
             (emacs-cpp-review--fail info status "its output is not JSON"))))
    (unless (consp envelope)
      (emacs-cpp-review--fail info status "its output is not a JSON object"))
    (when (alist-get 'is_error envelope)
      (emacs-cpp-review--fail info status
                              (format "it reported an error: %s"
                                      (alist-get 'result envelope))))
    (setq structured (alist-get 'structured_output envelope))
    (unless (and (consp structured) (assq 'findings structured))
      (emacs-cpp-review--fail info status "its output holds no structured_output findings"))
    (let* ((outcome (emacs-cpp-review--store (plist-get info :root)
                                             (alist-get 'findings structured)
                                             info status))
           (denied (alist-get 'permission_denials envelope))
           (cost (alist-get 'total_cost_usd envelope))
           (notes (append (plist-get outcome :notes)
                          (mapcar (lambda (d)
                                    (format "Refused: %s %S"
                                            (alist-get 'tool_name d)
                                            (alist-get 'tool_input d)))
                                  denied))))
      (emacs-cpp-review--log info status nil notes)
      (when denied
        (display-warning 'emacs-cpp-review
                         (format "The review's agent was refused %d tool call%s: %s"
                                 (length denied) (if (cdr denied) "s" "")
                                 (mapconcat (lambda (d) (alist-get 'tool_name d))
                                            denied ", "))))
      (emacs-cpp-review--refresh)
      (message "Review: %d finding%s in %d file%s, %d stale, %d outside the tree%s; C-c l e lists them"
               (plist-get outcome :placed) (if (= 1 (plist-get outcome :placed)) "" "s")
               (plist-get outcome :files) (if (= 1 (plist-get outcome :files)) "" "s")
               (plist-get outcome :stale) (plist-get outcome :outside)
               (if (numberp cost) (format ", %.2f USD" cost) "")))))

;;;; Findings

(defun emacs-cpp-review--type (severity)
  "Return the Flymake type for SEVERITY, a string of the schema's enum."
  (pcase severity
    ("error" :error)
    ("warning" :warning)
    ("note" :note)))

(defun emacs-cpp-review--locate (line text)
  "Return the number of the buffer's line nearest LINE whose text is TEXT.
Text is compared with surrounding whitespace trimmed.  Return nil if no
line has it."
  (let ((want (string-trim text)))
    (save-excursion
      (save-restriction
        (widen)
        (goto-char (point-min))
        ;; `forward-line' reports no shortfall when it stops at the end of a last
        ;; line without a newline, so the line reached is checked as well.
        (if (and (eql 0 (forward-line (1- line)))
                 (not (and (eobp) (bolp) (> line 1)))
                 (eql line (line-number-at-pos))
                 (equal want (string-trim (buffer-substring-no-properties
                                           (line-beginning-position)
                                           (line-end-position)))))
            line
          (let (best)
            (goto-char (point-min))
            (if (string-empty-p want)
                (let ((n 1))
                  (while (< (point) (point-max))
                    (when (string-blank-p (buffer-substring-no-properties
                                           (line-beginning-position) (line-end-position)))
                      (setq best (emacs-cpp-review--nearer line n best)))
                    (forward-line 1)
                    (cl-incf n)))
              ;; Lines are counted from the last match on, not from the start.
              (let ((from (point-min)) (n 1))
                (while (search-forward want nil t)
                  (let ((bol (line-beginning-position)))
                    (when (equal want (string-trim (buffer-substring-no-properties
                                                    bol (line-end-position))))
                      (setq n (+ n (count-lines from bol))
                            from bol
                            best (emacs-cpp-review--nearer line n best))))
                  (forward-line 1))))
            best))))))

(defun emacs-cpp-review--nearer (line candidate best)
  "Return CANDIDATE or BEST, whichever is nearer to LINE; BEST may be nil."
  (if (or (null best) (< (abs (- candidate line)) (abs (- best line))))
      candidate
    best))

(defun emacs-cpp-review--check (finding index)
  "Signal an error unless FINDING, the INDEXth, has the schema's fields."
  (let-alist finding
    (unless (and (stringp .file) (not (string-empty-p .file))
                 (natnump .line) (> .line 0) (stringp .text) (stringp .message)
                 (emacs-cpp-review--type .severity))
      (error "Finding %d does not match the schema: %S" index finding))))

(defun emacs-cpp-review--store (root findings info status)
  "Store FINDINGS of the review of ROOT (INFO, STATUS); return their counts.
The result is a plist: :placed, :files, :stale, :outside, and :notes, lines
for the log about the findings not placed."
  (let ((index 0) (placed 0) (stale 0) (outside 0) notes files)
    (condition-case err
        (dolist (finding findings)
          (emacs-cpp-review--check finding (cl-incf index)))
      (error (emacs-cpp-review--fail info status (error-message-string err))))
    (emacs-cpp-review--clear-store)
    (dolist (finding findings)
      (let-alist finding
        (let ((file (expand-file-name .file root)))
          (if (not (and (file-in-directory-p file root) (file-regular-p file)))
              (progn (cl-incf outside)
                     (push (format "Outside the tree or missing: %s:%d: %s"
                                   .file .line .message)
                           notes))
            (let* ((true (file-truename file))
                   (entry (list :line .line :text .text
                                :type (emacs-cpp-review--type .severity)
                                :message .message)))
              (if (emacs-cpp-review--place-in-file true entry)
                  (progn (cl-incf placed) (cl-pushnew true files :test #'equal))
                (cl-incf stale)
                (push (format "Stale (no line has its text): %s:%d: %s"
                              .file .line .message)
                      notes))
              (puthash true (append (gethash true emacs-cpp-review--findings)
                                    (list entry))
                       emacs-cpp-review--findings))))))
    (list :placed placed :files (length files) :stale stale :outside outside
          :notes (nreverse notes))))

(defun emacs-cpp-review--place-in-file (file entry)
  "Return ENTRY's line in FILE's current text, from its buffer if visited."
  (let ((buffer (find-buffer-visiting file)))
    (if buffer
        (with-current-buffer buffer
          (emacs-cpp-review--locate (plist-get entry :line) (plist-get entry :text)))
      (with-temp-buffer
        (insert-file-contents file)
        (emacs-cpp-review--locate (plist-get entry :line) (plist-get entry :text))))))

(defun emacs-cpp-review--clear-store ()
  "Forget the stored findings and their list entries."
  (clrhash emacs-cpp-review--findings)
  (maphash (lambda (_file entry)
             (setq flymake-list-only-diagnostics
                   (delq entry flymake-list-only-diagnostics)))
           emacs-cpp-review--listed)
  (clrhash emacs-cpp-review--listed))

(defun emacs-cpp-review--diagnostics (buffer)
  "Return Flymake diagnostics for the stored findings of BUFFER's file."
  (when-let* ((name (buffer-file-name buffer))
              (entries (gethash (file-truename name) emacs-cpp-review--findings)))
    (with-current-buffer buffer
      ;; `emacs-cpp-review--locate' answers an absolute line, and
      ;; `flymake-diag-region' counts from the narrowed start (T-241).
      (save-restriction
        (widen)
        (delq nil
              (mapcar
               (lambda (entry)
                 (when-let* ((line (emacs-cpp-review--locate (plist-get entry :line)
                                                             (plist-get entry :text)))
                             (region (flymake-diag-region buffer line)))
                   (flymake-make-diagnostic buffer (car region) (cdr region)
                                            (plist-get entry :type)
                                            (list emacs-cpp-review-origin nil
                                                  (plist-get entry :message)))))
               entries))))))

(defun emacs-cpp-review--list-entry (file entries &optional except)
  "Return a `flymake-list-only-diagnostics' entry for FILE's ENTRIES, or nil.
The text is a visiting buffer's, unless that buffer is EXCEPT, else the file's;
a file deleted since has no text, so no entry (this runs from `kill-buffer-hook',
where an error would keep the buffer).
Each diagnostic points at the first non-blank character of its line."
  (with-temp-buffer
    (let ((buffer (find-buffer-visiting file)))
      (cond ((and buffer (not (eq buffer except)))
             (insert (with-current-buffer buffer
                       (save-restriction
                         (widen)
                         (buffer-substring-no-properties (point-min) (point-max))))))
            ((file-readable-p file) (insert-file-contents file))))
    (when-let* ((diags
                 (delq nil
                       (mapcar
                        (lambda (entry)
                          (when-let* ((line (emacs-cpp-review--locate
                                             (plist-get entry :line)
                                             (plist-get entry :text))))
                            (goto-char (point-min))
                            (forward-line (1- line))
                            (back-to-indentation)
                            (flymake-make-diagnostic
                             file
                             (cons line (1+ (- (point) (line-beginning-position))))
                             nil (plist-get entry :type)
                             (list emacs-cpp-review-origin nil
                                   (plist-get entry :message)))))
                        entries))))
      (cons (concat file "#" emacs-cpp-review-origin) diags))))

(defun emacs-cpp-review--update-list (file &optional except)
  "Put FILE's findings in Flymake's project list unless a Flymake buffer has them.
FILE is a true file name.  A buffer other than EXCEPT that visits FILE with
Flymake on reports them through the backend; Flymake's list would show an
entry of this module's beside them twice, as its key is not the file name."
  (when-let* ((old (gethash file emacs-cpp-review--listed)))
    (setq flymake-list-only-diagnostics (delq old flymake-list-only-diagnostics))
    (remhash file emacs-cpp-review--listed))
  (when-let* ((entries (gethash file emacs-cpp-review--findings))
              ((not (cl-some
                     (lambda (buffer)
                       (and (not (eq buffer except))
                            (buffer-local-value 'flymake-mode buffer)
                            (buffer-file-name buffer)
                            (equal file (file-truename (buffer-file-name buffer)))))
                     (buffer-list))))
              (entry (emacs-cpp-review--list-entry file entries except)))
    (push entry flymake-list-only-diagnostics)
    (puthash file entry emacs-cpp-review--listed)))

(defun emacs-cpp-review--file (buffer)
  "Return BUFFER's true file name if the last review has findings for it."
  (when-let* (((> (hash-table-count emacs-cpp-review--findings) 0))
              (name (buffer-file-name buffer))
              (true (file-truename name))
              ((gethash true emacs-cpp-review--findings)))
    true))

(defun emacs-cpp-review--refresh ()
  "Show the stored findings: in Flymake buffers, else in Flymake's project list."
  (maphash (lambda (file _entries) (emacs-cpp-review--update-list file))
           emacs-cpp-review--findings)
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when (and (bound-and-true-p flymake-mode) buffer-file-name)
        (emacs-cpp-review--add-backend)
        (flymake-start)))))

;;;###autoload
(defun emacs-cpp-review-clear ()
  "Remove the last review's findings from Flymake (D-224)."
  (interactive)
  (emacs-cpp-review--clear-store)
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when (and (bound-and-true-p flymake-mode) buffer-file-name)
        (flymake-start))))
  (message "Review findings removed"))

;;;; The Flymake backend

(defun emacs-cpp-review-flymake (report-fn &rest _)
  "Flymake backend: report the stored review findings of this buffer's file.
REPORT-FN is Flymake's callback.  It never runs the agent (D-224)."
  (funcall report-fn (emacs-cpp-review--diagnostics (current-buffer))))

(defun emacs-cpp-review--add-backend ()
  "Add `emacs-cpp-review-flymake' to this buffer's Flymake backends, last.
Eglot replaces the buffer's list when it manages a buffer, so this runs from
`eglot-managed-mode-hook' as well as from `flymake-mode-hook' (through
`emacs-cpp-review--flymake-toggled')."
  (add-hook 'flymake-diagnostic-functions #'emacs-cpp-review-flymake 90 t))

(defun emacs-cpp-review--flymake-toggled ()
  "Add the backend; move this file's findings into or out of Flymake's list.
Runs from `flymake-mode-hook', when Flymake is turned on and when off."
  (emacs-cpp-review--add-backend)
  (when-let* ((file (emacs-cpp-review--file (current-buffer))))
    (emacs-cpp-review--update-list file)))

(defun emacs-cpp-review--buffer-killed ()
  "List this buffer's findings in Flymake's project list again as it goes.
Runs from `kill-buffer-hook'; the buffer being killed is still live then."
  (when-let* ((file (emacs-cpp-review--file (current-buffer))))
    (emacs-cpp-review--update-list file (current-buffer))))

(add-hook 'flymake-mode-hook #'emacs-cpp-review--flymake-toggled)
(add-hook 'eglot-managed-mode-hook #'emacs-cpp-review--add-backend)
(add-hook 'kill-buffer-hook #'emacs-cpp-review--buffer-killed)

(provide 'emacs-cpp-review)
;;; emacs-cpp-review.el ends here
