;;; emacs-cpp-refactor-test.el --- clang's refactoring tools from Emacs  -*- lexical-binding: t; -*-

;;; Commentary:

;; Tests in the shipped profile (D-094): `C-c l T' and `C-c l M' build their command
;; lines from the active preset's database and the platform's tool directory; a
;; missing tool is refused by name; clang-move runs where the old source's #include
;; of the old header starts.  `C-c l N' (D-097): the patched clang-change-namespace's
;; command line, refused when missing or for a name that is not a namespace; the
;; uses left are replaced in their buffers through an editable list.  The process
;; is a stub; real runs on a generated project are in journals 0063 and 0065.

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'init-test)

(defmacro emacs-cpp-refactor-test--with-project (&rest body)
  "Run BODY in a temporary preset project bound to `root', with stubbed tools.
`ran' holds (DIRECTORY ARGUMENTS) of each `compilation-start', the command line
split back into its arguments by sh (`split-string-shell-command' drops the text
before a quoted `|'); the stub calls `compilation-process-setup-function'
in its buffer, as `compilation-start' does before the process starts."
  (declare (indent 0))
  `(let* ((root (file-name-as-directory (file-truename (make-temp-file "emacs-cpp-ref" t))))
          (tools (file-name-as-directory (make-temp-file "emacs-cpp-tools" t)))
          (default-directory root)
          (emacs-cpp-presets-state-file (expand-file-name "state.eld" root))
          (emacs-cpp-default-llvm-tools-dir tools)
          (emacs-cpp-namespace-program (expand-file-name "clang-change-namespace" tools))
          (emacs-cpp-move-program (expand-file-name "clang-move" tools))
          ran)
     (unwind-protect
         (progn
           (dolist (tool '("run-clang-tidy" "clang-tidy" "clang-apply-replacements"
                           "clang-move" "clang-change-namespace"))
             (let ((file (expand-file-name tool tools)))
               ;; clang-move answers -dump_decls with one class, geom::Foo.
               (write-region (if (equal tool "clang-move")
                                 "#!/bin/sh
for a; do
  if [ \"$a\" = -dump_decls ]; then
    echo '[{\"DeclarationName\": \"geom::Foo\", \"DeclarationType\": \"Class\"}]'
  fi
done
"
                               "#!/bin/sh\n")
                             nil file)
               (set-file-modes file #o755)))
           (make-directory (expand-file-name "build/debug" root) t)
           (make-directory (expand-file-name "include/geom" root) t)
           (make-directory (expand-file-name "src" root) t)
           (write-region "{\"version\": 6, \"configurePresets\": [{\"name\": \"debug\",
  \"binaryDir\": \"${sourceDir}/build/${presetName}\"}]}" nil
                         (expand-file-name "CMakePresets.json" root))
           (write-region (format "[{\"directory\": %S, \"file\": \"src/a.cc\",
  \"command\": \"c++ -std=c++20 -c src/a.cc\"}]" root)
                         nil (expand-file-name "build/debug/compile_commands.json" root))
           (write-region "class Foo {};\n" nil (expand-file-name "include/geom/a.h" root))
           (write-region "#include \"geom/a.h\"\n" nil (expand-file-name "src/a.cc" root))
           (should (eql 0 (call-process "git" nil nil nil "init" "-q")))
           (cl-letf (((symbol-function 'compilation-start)
                      (lambda (command &rest _)
                        (push (list default-directory
                                    (process-lines "sh" "-c" (concat "printf '%s\\n' "
                                                                     command)))
                              ran)
                        (with-current-buffer (get-buffer-create " *emacs-cpp-refactor-test*")
                          (funcall compilation-process-setup-function)
                          (current-buffer))))
                     ((symbol-function 'save-some-buffers) #'ignore))
             ,@body))
       (delete-directory root t)
       (delete-directory tools t))))

(ert-deftest emacs-cpp-refactor-tidy-fix-command ()
  "D-094: run-clang-tidy -fix on the preset's database, the fixes formatted
\(T-261); checks as one argument."
  (init-test--load)
  (emacs-cpp-refactor-test--with-project
    (emacs-cpp-refactor-tidy-fix "-*,modernize-use-nullptr")
    (pcase-let ((`(,dir ,args) (car ran)))
      (should (equal dir root))
      (should (equal (file-name-nondirectory (car args)) "run-clang-tidy"))
      (should (equal (cdr args)
                     (list "-p" (concat root "build/debug") "-fix" "-format" "-quiet"
                           "-clang-tidy-binary" (concat emacs-cpp-default-llvm-tools-dir "clang-tidy")
                           "-clang-apply-replacements-binary"
                           (concat emacs-cpp-default-llvm-tools-dir "clang-apply-replacements")
                           "-checks=-*,modernize-use-nullptr"))))
    ;; Empty checks: the project's .clang-tidy.
    (emacs-cpp-refactor-tidy-fix "")
    (should-not (seq-find (lambda (a) (string-prefix-p "-checks" a)) (cadr (car ran))))))

(ert-deftest emacs-cpp-refactor-move-command ()
  "D-094: clang-move from the include root, new header relative to it, the old
header including the new one."
  (init-test--load)
  (emacs-cpp-refactor-test--with-project
    (emacs-cpp-refactor-move "geom::Foo" (concat root "include/geom/a.h") (concat root "src/a.cc")
                             (concat root "include/geom/b.h") (concat root "src/b.cc"))
    (pcase-let ((`(,dir ,args) (car ran)))
      (should (equal dir (concat root "include/")))
      (should (member "-names=geom::Foo" args))
      (should (member "-style=file" args))
      (should (member "-new_header=geom/b.h" args))
      (should (member (concat "-old_cc=" root "src/a.cc") args))
      (should (member "-old_depend_on_new" args)))
    ;; A source that does not include the header is refused.
    (write-region "int x;\n" nil (expand-file-name "src/a.cc" root))
    (should-error (emacs-cpp-refactor-move "geom::Foo" (concat root "include/geom/a.h")
                                           (concat root "src/a.cc")
                                           (concat root "include/geom/b.h")
                                           (concat root "src/b.cc"))
                  :type 'user-error)))

(defmacro emacs-cpp-refactor-test--with-link (link &rest body)
  "Run BODY with LINK bound to a new symbolic link to `root', with a final slash."
  (declare (indent 1))
  `(let ((,link (file-name-as-directory (make-temp-name
                                         (expand-file-name "emacs-cpp-link"
                                                           temporary-file-directory)))))
     (make-symbolic-link (directory-file-name root) (directory-file-name ,link))
     (unwind-protect (progn ,@body)
       (delete-file (directory-file-name ,link)))))

(ert-deftest emacs-cpp-refactor-move-through-a-link ()
  "D-277: files named through a link go to clang-move by true name, which it
compares; the closing message names the new source relative to the root."
  (init-test--load)
  (emacs-cpp-refactor-test--with-project
    (emacs-cpp-refactor-test--with-link link
      (let ((default-directory link)
            note)
        (emacs-cpp-refactor-move "geom::Foo" (concat link "include/geom/a.h")
                                 (concat link "src/a.cc")
                                 (concat link "include/geom/b.h")
                                 (concat link "src/b.cc"))
        (pcase-let ((`(,dir ,args) (car ran)))
          (should (equal dir (concat root "include/")))
          (should (member (concat "-old_header=" root "include/geom/a.h") args))
          (should (member (concat "-old_cc=" root "src/a.cc") args))
          (should (member "-new_header=geom/b.h" args))
          (should (member (concat "-new_cc=" root "src/b.cc") args))
          (should (equal (car (last args)) (concat root "src/a.cc"))))
        (cl-letf (((symbol-function 'message)
                   (lambda (format &rest args) (setq note (apply #'format format args)))))
          (with-current-buffer " *emacs-cpp-refactor-test*"
            (run-hook-with-args 'compilation-finish-functions (current-buffer) "exit\n")))
        (should (equal note "Moved geom::Foo; add src/b.cc to its target in CMakeLists.txt"))
        (kill-buffer " *emacs-cpp-refactor-test*")))))

(ert-deftest emacs-cpp-refactor-root-spellings ()
  "D-277: the root as given, its true name, and the database's spelling, once each."
  (init-test--load)
  (emacs-cpp-refactor-test--with-project
    (emacs-cpp-refactor-test--with-link link
      (should (equal (emacs-cpp-refactor--root-spellings root (list (concat root "src/a.cc")))
                     (list (directory-file-name root))))
      (should (equal (emacs-cpp-refactor--root-spellings
                      root (list (concat link "src/a.cc") (concat link "src/b.cc")
                                 "/nonexistent/x.cc"))
                     (list (directory-file-name root) (directory-file-name link))))
      (should (equal (emacs-cpp-refactor--root-spellings link nil)
                     (list (directory-file-name link) (directory-file-name root)))))))

(ert-deftest emacs-cpp-refactor-change-namespace-through-a-link ()
  "D-277: a database that spells the root through a link: the file pattern names
that spelling too, so the tool changes the project's files."
  (init-test--load)
  (emacs-cpp-refactor-test--with-project
    (emacs-cpp-refactor-test--with-link link
      (write-region (format "[{\"directory\": %S, \"file\": \"src/a.cc\",
  \"command\": \"c++ -std=c++20 -c src/a.cc\"}]" link)
                    nil (expand-file-name "build/debug/compile_commands.json" root))
      (let ((buffer (emacs-cpp-refactor-change-namespace "geom" "shapes")))
        (should (member (concat "-file_pattern=^("
                                (emacs-cpp-refactor--ere-quote (directory-file-name root))
                                "|"
                                (emacs-cpp-refactor--ere-quote (directory-file-name link))
                                ")/")
                        (cadr (car ran))))
        (with-current-buffer buffer
          (run-hook-with-args 'compilation-finish-functions buffer "interrupt\n"))
        (kill-buffer buffer)))))

(ert-deftest emacs-cpp-refactor-revert-through-a-link ()
  "D-277: a buffer visiting a project file through a link is reverted too."
  (init-test--load)
  (emacs-cpp-refactor-test--with-project
    (emacs-cpp-refactor-test--with-link link
      (let ((buffer (find-file-noselect (concat link "src/a.cc"))))
        (unwind-protect
            (progn
              (sleep-for 1.1)          ; a modification time the buffer has not seen
              (write-region "int changed;\n" nil (concat root "src/a.cc"))
              (emacs-cpp-refactor--revert root)
              (should (equal (with-current-buffer buffer (buffer-string))
                             "int changed;\n")))
          (kill-buffer buffer))))))

(ert-deftest emacs-cpp-refactor-move-refusals ()
  "T-265: a name clang-move does not find (an unqualified one among them) and a
new file that is an old one are refused before anything runs."
  (init-test--load)
  (emacs-cpp-refactor-test--with-project
    (let ((header (concat root "include/geom/a.h"))
          (source (concat root "src/a.cc")))
      (dolist (names '("Foo" "geom::Bar" "geom::Foo,Bar"))
        (should (string-match-p
                 "finds no .* in a.h (it wants qualified names); there: geom::Foo"
                 (cadr (should-error (emacs-cpp-refactor-move
                                      names header source
                                      (concat root "include/geom/b.h")
                                      (concat root "src/b.cc"))
                                     :type 'user-error)))))
      (dolist (new (list (list header (concat root "src/b.cc"))
                         (list (concat root "include/geom/b.h") source)
                         (list (concat root "include/geom/b.h")
                               (concat root "include/geom/b.h"))))
        (should (string-match-p "must be new files"
                                (cadr (should-error
                                       (apply #'emacs-cpp-refactor-move
                                              "geom::Foo" header source new)
                                       :type 'user-error)))))
      ;; "::geom::Foo" names the same class.
      (emacs-cpp-refactor-move "::geom::Foo" header source
                               (concat root "include/geom/b.h") (concat root "src/b.cc"))
      (should (member "-names=::geom::Foo" (cadr (car ran))))
      (should (length= ran 1)))))

(ert-deftest emacs-cpp-refactor-missing-tool ()
  "D-094, D-280: a missing tool is refused by name: one of the platform's
directory, and the patched clang-move, named with its build script."
  (init-test--load)
  (emacs-cpp-refactor-test--with-project
    (delete-file (expand-file-name "clang-move" emacs-cpp-default-llvm-tools-dir))
    (let ((err (should-error (emacs-cpp-refactor-move
                              "geom::Foo" (concat root "include/geom/a.h")
                              (concat root "src/a.cc") (concat root "include/geom/b.h")
                              (concat root "src/b.cc"))
                             :type 'user-error)))
      (should (string-search "packaging/clang-move/build.sh" (cadr err))))
    (should-not ran)
    (delete-file (expand-file-name "clang-tidy" emacs-cpp-default-llvm-tools-dir))
    (should-error (emacs-cpp-refactor-tidy-fix "") :type 'user-error)))

(ert-deftest emacs-cpp-refactor-change-namespace-command ()
  "D-097: the patched tool in place on every source of the database, limited to
the project's files; refused when missing or for a name that is no namespace.
D-253: the sources in a response file in the build directory, removed when the
run ends."
  (init-test--load)
  (emacs-cpp-refactor-test--with-project
    (let* ((buffer (emacs-cpp-refactor-change-namespace "geom" "shapes::two"))
           (list (concat root "build/debug/emacs-cpp-change-namespace.rsp")))
      (pcase-let ((`(,dir ,args) (car ran)))
        (should (equal dir root))
        (should (equal args
                       (list emacs-cpp-namespace-program
                             "-old_namespace=geom" "-new_namespace=shapes::two"
                             (concat "-file_pattern=^("
                                     (emacs-cpp-refactor--ere-quote
                                      (directory-file-name root))
                                     ")/")
                             "-i" "-p" (concat root "build/debug")
                             (concat "@" list)))))
      (should (equal (with-temp-buffer (insert-file-contents list) (buffer-string))
                     (format "\"%ssrc/a.cc\"\n" root)))
      (with-current-buffer buffer
        (run-hook-with-args 'compilation-finish-functions buffer "interrupt\n"))
      (should-not (file-exists-p list))
      (kill-buffer buffer))
    (dolist (name '("" "a b" "::geom" "geom::" "1geom" "a::::b"))
      (should-error (emacs-cpp-refactor-change-namespace name "shapes") :type 'user-error)
      (should-error (emacs-cpp-refactor-change-namespace "geom" name) :type 'user-error))
    (delete-file emacs-cpp-namespace-program)
    (should-error (emacs-cpp-refactor-change-namespace "geom" "shapes") :type 'user-error)))

(ert-deftest emacs-cpp-refactor-change-namespace-again-while-running ()
  "T-240: a second `C-c l N' while the first runs kills it (the user answered yes);
the first run's end removes the response file, so the second run's list is written
after it, and its tool finds the file."
  (init-test--load)
  (let ((real-compilation-start (symbol-function 'compilation-start)))
    (emacs-cpp-refactor-test--with-project
      (let ((log (expand-file-name "tool.log" root))
            (lines (lambda (file)
                     (and (file-exists-p file)
                          (with-temp-buffer
                            (insert-file-contents file)
                            (split-string (buffer-string) "\n" t)))))
            (wait (lambda (predicate)
                    (let ((deadline (+ (float-time) 10)))
                      (while (and (not (funcall predicate)) (< (float-time) deadline))
                        (accept-process-output nil 0.1))
                      (funcall predicate))))
            buffer)
        ;; The tool notes whether its `@FILE' exists, then runs for a while.
        (write-region (format "#!/bin/sh
for a in \"$@\"; do last=$a; done
if [ -e \"${last#@}\" ]; then echo present >> %s; else echo missing >> %s; fi
sleep 3
" (shell-quote-argument log) (shell-quote-argument log))
                      nil emacs-cpp-namespace-program)
        (unwind-protect
            (cl-letf (((symbol-function 'compilation-start) real-compilation-start)
                      ((symbol-function 'yes-or-no-p) (lambda (&rest _) t))
                      ((symbol-function 'emacs-cpp-refactor--namespace-uses) #'ignore))
              (setq buffer (emacs-cpp-refactor-change-namespace "geom" "shapes"))
              (should (funcall wait (lambda () (funcall lines log))))
              (should (eq (emacs-cpp-refactor-change-namespace "geom" "shapes") buffer))
              (should (funcall wait (lambda () (= (length (funcall lines log)) 2))))
              (should (equal (funcall lines log) '("present" "present"))))
          (when (buffer-live-p buffer)
            (let ((process (get-buffer-process buffer)))
              (when process (delete-process process)))
            (kill-buffer buffer)))))))

(ert-deftest emacs-cpp-refactor-response-file-quote ()
  "D-253: a source in double quotes, its backslashes and double quotes escaped, as
LLVM's GNU tokenizer reads a response file (checked with clang 23, 2026-12-07)."
  (init-test--load)
  (should (equal (emacs-cpp-refactor--response-file-quote "/a b/x.cc")
                 "\"/a b/x.cc\""))
  (should (equal (emacs-cpp-refactor--response-file-quote "/q\"u/back\\s.cc")
                 "\"/q\\\"u/back\\\\s.cc\"")))

(ert-deftest emacs-cpp-refactor-ere-quote ()
  "D-097: a root with regular expression characters matches only itself."
  (init-test--load)
  (should (equal (emacs-cpp-refactor--ere-quote "/a.b/c++ (x)/[y]|z$^{1}?*")
                 "/a\\.b/c\\+\\+ \\(x\\)/\\[y\\]\\|z\\$\\^\\{1\\}\\?\\*")))

(ert-deftest emacs-cpp-refactor-namespace-uses ()
  "D-097: the uses `geom::' left become `shapes::' in their buffers, not on disk,
through a grep-edit list; a longer name, a nested namespace and the namespace's
name without `::' stay; nothing left, no list."
  (init-test--load)
  (emacs-cpp-refactor-test--with-project
    (let* ((file (expand-file-name "src/use.cc" root))
           (text "geom::X a; mygeom::Y b; outer::geom::Z c;\n::geom::W d;\nusing namespace geom;\nint e;\n")
           (list (progn (write-region text nil file)
                        (emacs-cpp-refactor--namespace-uses root "geom" "shapes"))))
      (unwind-protect
          (progn
            (should (eq (buffer-local-value 'major-mode list) 'grep-edit-mode))
            (with-current-buffer (find-buffer-visiting file)
              (should (equal (buffer-string)
                             (concat "shapes::X a; mygeom::Y b; outer::geom::Z c;\n"
                                     "::shapes::W d;\nusing namespace geom;\nint e;\n")))
              (should (buffer-modified-p)))
            (should (equal (with-temp-buffer (insert-file-contents file) (buffer-string))
                           text))
            (should-not (emacs-cpp-refactor--namespace-uses root "nowhere" "shapes")))
        (with-current-buffer (find-buffer-visiting file) (set-buffer-modified-p nil))
        (kill-buffer (find-buffer-visiting file))
        (kill-buffer list)))))

(ert-deftest emacs-cpp-refactor-keys ()
  "D-094, D-097: `C-c l T', `C-c l M' and `C-c l N'."
  (init-test--load)
  (should (eq (keymap-lookup emacs-cpp-code-map "T") #'emacs-cpp-refactor-tidy-fix))
  (should (eq (keymap-lookup emacs-cpp-code-map "M") #'emacs-cpp-refactor-move))
  (should (eq (keymap-lookup emacs-cpp-code-map "N") #'emacs-cpp-refactor-change-namespace)))

(ert-deftest emacs-cpp-refactor-namespace-program-ignores-home ()
  "T-263, D-280: the patched tools' default programs lie under the login's home,
whatever HOME says, so a walkthrough copy's HOME and `make doctor' under it find
the builds in ~/opt."
  (init-test--load)
  (let ((module (expand-file-name "lisp/emacs-cpp-refactor.el" emacs-cpp-root)))
    (pcase-dolist (`(,symbol . ,file)
                   '((emacs-cpp-namespace-program
                      . "opt/clang-change-namespace/bin/clang-change-namespace")
                     (emacs-cpp-move-program . "opt/clang-move/bin/clang-move")))
      (let ((expected (expand-file-name file (concat "~" (user-login-name))))
            (value (let ((process-environment (cons "HOME=/nonexistent-home"
                                                    process-environment)))
                     (emacs-cpp-checks-defined-value module symbol))))
        (should (equal value expected))
        (should-not (string-prefix-p "/nonexistent-home" value))
        (should (file-name-absolute-p value))))))

;;;; The Mac's tools directory (D-206)

(ert-deftest emacs-cpp-refactor-newest-llvm-tools-dir ()
  "The Mac's defaults take the newest llvm-N that holds clang-tidy, N as a number."
  (skip-unless (eq system-type 'darwin))
  (init-test--load)
  (let ((libexec (make-temp-file "emacs-cpp-llvm" t)))
    (unwind-protect
        (progn
          (should-not (emacs-cpp-default--newest-llvm-tools-dir libexec))
          (dolist (name '("llvm-9" "llvm-21" "llvm-23"))
            (make-directory (expand-file-name (concat name "/bin") libexec) t))
          ;; llvm-23 without clang-tidy (the lldb port alone) does not count.
          (dolist (name '("llvm-9" "llvm-21"))
            (let ((tool (expand-file-name (concat name "/bin/clang-tidy") libexec)))
              (write-region "" nil tool nil 'silent)
              (set-file-modes tool #o755)))
          (should (equal (emacs-cpp-default--newest-llvm-tools-dir libexec)
                         (expand-file-name "llvm-21/bin" libexec))))
      (delete-directory libexec t)))
  ;; On this machine: a directory with the tools `C-c l T' runs.
  (should (file-executable-p
           (expand-file-name "clang-tidy" emacs-cpp-default-llvm-tools-dir))))

(provide 'emacs-cpp-refactor-test)
;;; emacs-cpp-refactor-test.el ends here
