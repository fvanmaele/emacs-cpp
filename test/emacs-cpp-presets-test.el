;;; emacs-cpp-presets-test.el --- Tests for lisp/emacs-cpp-presets.el  -*- lexical-binding: t; -*-

;;; Commentary:

;; Unit tests on temporary project directories; no cmake or clangd needed.

;;; Code:

(require 'ert)
(require 'cl-lib)

;; project.el writes every project it finds to `project-list-file', named when
;; project.el loads; these tests load it before init-test redirects the home, so
;; the list goes to a temporary file, not the owner's ~/.emacs.d/projects.eld.
(defvar project-list-file)
(let ((dir (make-temp-file "emacs-cpp-test-projects" t)))
  (setq project-list-file (expand-file-name "projects.eld" dir))
  (add-hook 'kill-emacs-hook (lambda () (delete-directory dir t))))

(require 'emacs-cpp-presets)

(defconst emacs-cpp-presets-test--presets
  "{\"version\": 6, \"configurePresets\": [
     {\"name\": \"base\", \"hidden\": true, \"generator\": \"Ninja\",
      \"binaryDir\": \"${sourceDir}/build/${presetName}\",
      \"environment\": {\"FLAVOUR\": \"base\"}},
     {\"name\": \"debug\", \"inherits\": \"base\"},
     {\"name\": \"release\", \"inherits\": [\"base\"],
      \"binaryDir\": \"out/$env{FLAVOUR}-${generator}\"}]}"
  "A presets file like the reference project's, plus macros and an override.")

(defmacro emacs-cpp-presets-test--with-project (files &rest body)
  "Create FILES, an alist (NAME . CONTENT), in a temporary `root'; run BODY.
`emacs-cpp-presets-state-file' is redirected into the temporary directory."
  (declare (indent 1))
  `(let* ((root (file-name-as-directory
                (file-truename (make-temp-file "emacs-cpp-presets-test" t))))
          (emacs-cpp-presets-state-file (expand-file-name "state.eld" root)))
     (unwind-protect
         (progn
           (pcase-dolist (`(,name . ,content) ,files)
             (let ((file (expand-file-name name root)))
               (make-directory (file-name-directory file) t)
               (write-region content nil file)))
           ,@body)
       (delete-directory root t))))

(ert-deftest emacs-cpp-presets-visible-names-skip-hidden ()
  (emacs-cpp-presets-test--with-project
      `(("CMakePresets.json" . ,emacs-cpp-presets-test--presets))
    (should (equal (emacs-cpp-presets-visible-names root)
                   '("debug" "release")))))

(ert-deftest emacs-cpp-presets-binary-dir-follows-inherits-and-macros ()
  (emacs-cpp-presets-test--with-project
      `(("CMakePresets.json" . ,emacs-cpp-presets-test--presets))
    (should (equal (emacs-cpp-presets-binary-dir root "debug")
                   (expand-file-name "build/debug" root)))
    ;; Own binaryDir overrides the parent's; relative to the source directory.
    (should (equal (emacs-cpp-presets-binary-dir root "release")
                   (expand-file-name "out/base-Ninja" root)))))

(ert-deftest emacs-cpp-presets-user-presets-are-read ()
  (emacs-cpp-presets-test--with-project
      `(("CMakePresets.json" . ,emacs-cpp-presets-test--presets)
        ("CMakeUserPresets.json" .
         "{\"version\": 6, \"configurePresets\": [{\"name\": \"mine\", \"inherits\": \"base\"}]}"))
    (should (equal (emacs-cpp-presets-visible-names root)
                   '("debug" "release" "mine")))
    (should (equal (emacs-cpp-presets-binary-dir root "mine")
                   (expand-file-name "build/mine" root)))))

(defconst emacs-cpp-presets-test--conditional
  "{\"version\": 6, \"configurePresets\": [
     {\"name\": \"mac-only\", \"binaryDir\": \"b/m\",
      \"condition\": {\"type\": \"equals\", \"lhs\": \"${hostSystemName}\",
                      \"rhs\": \"Darwin\"}},
     {\"name\": \"linux-only\", \"binaryDir\": \"b/l\",
      \"condition\": {\"type\": \"inList\", \"string\": \"${hostSystemName}\",
                      \"list\": [\"Linux\"]}},
     {\"name\": \"never\", \"binaryDir\": \"b/n\", \"condition\": false},
     {\"name\": \"inherits-never\", \"inherits\": \"never\"},
     {\"name\": \"own-null\", \"inherits\": \"never\", \"condition\": null},
     {\"name\": \"null-parent\", \"binaryDir\": \"b/p\", \"condition\": null},
     {\"name\": \"skips-null\", \"inherits\": [\"null-parent\", \"never\"]},
     {\"name\": \"composite\", \"binaryDir\": \"b/c\",
      \"condition\": {\"type\": \"allOf\", \"conditions\": [
        {\"type\": \"const\", \"value\": true},
        {\"type\": \"not\", \"condition\":
          {\"type\": \"notEquals\", \"lhs\": \"${presetName}\", \"rhs\": \"composite\"}},
        {\"type\": \"anyOf\", \"conditions\": [false, true]}]}}]}"
  "Presets enabled or disabled by `condition', directly and through `inherits'.")

(ert-deftest emacs-cpp-presets-conditions-disable-presets ()
  "As CMake: a false condition disables a preset and the presets inheriting it;
a parent's null condition is not inherited, a preset's own null enables it."
  (emacs-cpp-presets-test--with-project
      `(("CMakePresets.json" . ,emacs-cpp-presets-test--conditional))
    (should (equal (emacs-cpp-presets-visible-names root)
                   (list (if (eq system-type 'darwin) "mac-only" "linux-only")
                         "own-null" "null-parent" "composite")))
    ;; The first enabled preset is the default; a disabled one cannot be chosen.
    (should (equal (emacs-cpp-presets-active root)
                   (if (eq system-type 'darwin) "mac-only" "linux-only")))
    (let ((default-directory root))
      (should (eql 0 (call-process "git" nil nil nil "init" "-q")))
      (should (string-match-p
               "no enabled, non-hidden configure preset \"never\""
               (cadr (should-error (emacs-cpp-presets-select "never") :type 'user-error))))))
  ;; Regular expressions are ECMAScript in CMake: refused, not guessed.
  (emacs-cpp-presets-test--with-project
      '(("CMakePresets.json" .
         "{\"version\": 6, \"configurePresets\": [{\"name\": \"r\",
            \"condition\": {\"type\": \"matches\", \"string\": \"x\", \"regex\": \"x\"}}]}"))
    (should-error (emacs-cpp-presets-visible-names root))))

(ert-deftest emacs-cpp-presets-environment-as-cmake ()
  "$env{} takes the preset's environment, expanded; null unsets; cycles stop."
  (emacs-cpp-presets-test--with-project
      '(("CMakePresets.json" .
         "{\"version\": 6, \"configurePresets\": [
            {\"name\": \"p\", \"binaryDir\": \"out/$env{DIR}/$env{HOME}x\",
             \"environment\": {\"DIR\": \"${presetName}-$env{KIND}\",
                             \"KIND\": \"fast\", \"HOME\": null}},
            {\"name\": \"c\", \"binaryDir\": \"$env{A}\",
             \"environment\": {\"A\": \"$env{B}\", \"B\": \"$env{A}\"}}]}"))
    (should (equal (emacs-cpp-presets-binary-dir root "p")
                   (expand-file-name "out/p-fast/x" root)))
    (should-error (emacs-cpp-presets-binary-dir root "c"))))

(ert-deftest emacs-cpp-presets-errors-instead-of-guessing ()
  ;; No presets file at all (D-005).
  (emacs-cpp-presets-test--with-project '(("README" . ""))
    (should-error (emacs-cpp-presets-read root) :type 'user-error))
  ;; `include' is not supported.
  (emacs-cpp-presets-test--with-project
      '(("CMakePresets.json" . "{\"version\": 6, \"include\": [\"x.json\"]}"))
    (should-error (emacs-cpp-presets-read root)))
  ;; Unknown macro, inheritance cycle, duplicate name.
  (emacs-cpp-presets-test--with-project
      '(("CMakePresets.json" .
         "{\"version\": 6, \"configurePresets\": [
            {\"name\": \"v\", \"binaryDir\": \"$vendor{x}/b\"},
            {\"name\": \"a\", \"inherits\": \"b\"}, {\"name\": \"b\", \"inherits\": \"a\"}]}"))
    (should-error (emacs-cpp-presets-binary-dir root "v"))
    (should-error (emacs-cpp-presets-resolve (emacs-cpp-presets-read root) "a")))
  (emacs-cpp-presets-test--with-project
      '(("CMakePresets.json" .
         "{\"version\": 6, \"configurePresets\": [{\"name\": \"d\"}, {\"name\": \"d\"}]}"))
    (should-error (emacs-cpp-presets-read root))))

(ert-deftest emacs-cpp-presets-active-defaults-stores-and-rejects-stale ()
  (emacs-cpp-presets-test--with-project
      `(("CMakePresets.json" . ,emacs-cpp-presets-test--presets))
    (should (equal (emacs-cpp-presets-active root) "debug"))
    (emacs-cpp-presets--store root "release")
    (should (equal (emacs-cpp-presets-active root) "release"))
    ;; A stored preset that disappeared is an error, not a silent default.
    (emacs-cpp-presets--store root "gone")
    (should-error (emacs-cpp-presets-active root) :type 'user-error)
    ;; ... which `C-c l P' replaces: its prompt offers the first preset instead.
    (let ((default-directory root)
          offered)
      (should (eql 0 (call-process "git" nil nil nil "init" "-q")))
      (cl-letf (((symbol-function 'completing-read)
                 (lambda (_prompt _collection &optional _pred _match _initial _hist def &rest _)
                   (setq offered def))))
        (call-interactively #'emacs-cpp-presets-select))
      (should (equal offered "debug"))
      (should (equal (emacs-cpp-presets-active root) "debug")))))

(ert-deftest emacs-cpp-presets-select-restarts-the-projects-clangd ()
  "T-191: `C-c l P' from a Python buffer restarts the project's clangd, not ty.
T-239: connected at once in the C++ buffer, not when a command next ends there."
  (require 'c-ts-mode)
  (require 'eglot)                      ; its load would replace the stubs below
  (emacs-cpp-presets-test--with-project
      `(("CMakePresets.json" . ,emacs-cpp-presets-test--presets))
    (let ((default-directory root)
          (cc (generate-new-buffer "a.cc"))
          (py (generate-new-buffer "a.py"))
          shut connected)
      (should (eql 0 (call-process "git" nil nil nil "init" "-q")))
      (unwind-protect
          (progn
            (with-current-buffer cc
              (setq default-directory root)
              (setq-local major-mode 'c++-ts-mode))
            (with-current-buffer py
              (setq default-directory root)
              (setq-local major-mode 'python-ts-mode))
            (cl-letf (((symbol-function 'eglot-managed-p) (lambda () t))
                      ((symbol-function 'eglot-current-server)
                       (lambda () (if (eq (current-buffer) cc) 'clangd 'ty)))
                      ((symbol-function 'eglot-shutdown)
                       (lambda (server &rest _) (push server shut)))
                      ;; eglot's own `eglot-ensure' stays: it only arms a hook in
                      ;; the C++ buffer, and nothing connects (T-239).
                      ((symbol-function 'eglot--guess-contact)
                       (lambda (&rest _)
                         (list 'c++-ts-mode 'project 'eglot-lsp-server '("clangd")
                               "cpp")))
                      ((symbol-function 'eglot--connect)
                       (lambda (&rest _) (push (current-buffer) connected))))
              (with-current-buffer py
                (emacs-cpp-presets-select "release"))
              (should (equal shut '(clangd)))
              (should (equal connected (list cc)))
              (should (equal (emacs-cpp-presets-active root) "release"))
              ;; No C or C++ buffer with a server: nothing restarts.
              (kill-buffer cc)
              (setq shut nil connected nil)
              (with-current-buffer py
                (emacs-cpp-presets-select "debug"))
              (should-not shut)
              (should-not connected)))
        (when (buffer-live-p cc) (kill-buffer cc))
        (kill-buffer py)))))

(ert-deftest emacs-cpp-presets-database-must-carry-std ()
  (emacs-cpp-presets-test--with-project
      '(("ok.json" . "[{\"file\": \"a.cc\", \"command\": \"c++ -std=c++20 -c a.cc\"},
                      {\"file\": \"b.cc\", \"arguments\": [\"c++\", \"-std=gnu++20\", \"b.cc\"]}]")
        ("bad.json" . "[{\"file\": \"a.cc\", \"command\": \"c++ -c a.cc\"}]")
        ("empty.json" . "[]"))
    (should-not (emacs-cpp-presets-check-database (expand-file-name "ok.json" root)))
    (should-error (emacs-cpp-presets-check-database (expand-file-name "bad.json" root))
                  :type 'user-error)
    ;; No entries: every file would get clangd's fallback flags.
    (should-error (emacs-cpp-presets-check-database (expand-file-name "empty.json" root))
                  :type 'user-error)))

(ert-deftest emacs-cpp-presets-clangd-contact ()
  (emacs-cpp-presets-test--with-project
      `(("CMakePresets.json" . ,emacs-cpp-presets-test--presets))
    (let ((project (cons 'transient root))
          (warning-minimum-log-level :emergency))
      ;; Not configured yet: refused with the command to run.
      (should-error (emacs-cpp-presets-clangd-contact nil project) :type 'user-error)
      (make-directory (expand-file-name "build/debug" root) t)
      (write-region "[{\"file\": \"a.cc\", \"command\": \"c++ -std=c++20 -c a.cc\"}]"
                    nil (expand-file-name "build/debug/compile_commands.json" root))
      (should (equal (emacs-cpp-presets-clangd-contact nil project)
                     (list "clangd" (concat "--compile-commands-dir="
                                            (expand-file-name "build/debug" root))
                           "--rename-file-limit=0"
                           ;; clangd's file status for the parse sign (D-232).
                           :initializationOptions '(:clangdFileStatus t)))))))

(ert-deftest emacs-cpp-presets-clangd-contact-refuses-every-mistake-loudly ()
  "D-018: unreadable presets, a database still being written and an empty one
are refused with an error-level warning naming the file, not only logged."
  (dolist (case '(("presets" "{\"version\": 6, \"configurePresets\": ["
                   "[{\"file\": \"a.cc\", \"command\": \"c++ -std=c++20 -c a.cc\"}]"
                   "CMakePresets.json is not valid JSON")
                  ("truncated" nil "[{\"directory\":"
                   "compile_commands.json is not valid JSON")
                  ("empty" nil "[]" "compile_commands.json lists no compile commands")))
    (pcase-let ((`(,label ,presets ,database ,expected) case))
      (emacs-cpp-presets-test--with-project
          `(("CMakePresets.json" . ,(or presets emacs-cpp-presets-test--presets))
            ("build/debug/compile_commands.json" . ,database))
        (let ((project (cons 'transient root))
              warnings)
          (cl-letf (((symbol-function 'display-warning)
                     (lambda (type message &optional level _buffer)
                       (push (list type level message) warnings))))
            (should-error (emacs-cpp-presets-clangd-contact nil project)
                          :type 'user-error))
          (should (equal (list label 1) (list label (length warnings))))
          (pcase-let ((`(,type ,level ,message) (car warnings)))
            (should (equal (list label 'emacs-cpp :error)
                           (list label type level)))
            (should (string-match-p (regexp-quote expected) message))))))))

(ert-deftest emacs-cpp-presets-source-missing-from-database ()
  "D-068: an existing source the database does not list is missing; a header,
a file not yet saved and a listed source are not; a changed database is re-read."
  (emacs-cpp-presets-test--with-project
      '(("src/a.cc" . "int a;\n") ("src/b.cpp" . "int b;\n") ("src/c.h" . "int c;\n")
        ("src/d.c" . "int d;\n"))
    (let ((database (expand-file-name "compile_commands.json" root))
          (emacs-cpp-presets--database-files nil))
      (write-region (format "[{\"directory\": \"%s\", \"file\": \"src/a.cc\",
                              \"command\": \"c++ -std=c++20 -c src/a.cc\"}]" root)
                    nil database)
      (should-not (emacs-cpp-presets-source-missing-p
                   (expand-file-name "src/a.cc" root) database))
      (should (emacs-cpp-presets-source-missing-p
               (expand-file-name "src/b.cpp" root) database))
      (dolist (file '("src/c.h" "src/new.cc" "src/d.c"))
        (should-not (emacs-cpp-presets-source-missing-p
                     (expand-file-name file root) database)))
      ;; b.cpp added to CMakeLists.txt and configured: listed from now on.
      (write-region (format "[{\"directory\": \"%s\", \"file\": \"%s\",
                              \"command\": \"c++ -std=c++20 -c b.cpp\"}]"
                            root (expand-file-name "src/b.cpp" root))
                    nil database)
      (set-file-times database (time-add nil 10))
      (should-not (emacs-cpp-presets-source-missing-p
                   (expand-file-name "src/b.cpp" root) database)))))

(defun emacs-cpp-presets-test--fake-clangd (dir name help)
  "Write an executable NAME in DIR whose --help-hidden prints HELP."
  (let ((file (expand-file-name name dir)))
    (write-region (format "#!/bin/sh\nprintf '%%s\\n' '%s'\n" help) nil file)
    (set-file-modes file #o755)
    file))

(ert-deftest emacs-cpp-presets-patched-clangd-program ()
  "D-026: a configured clangd must exist and support the patched flags."
  (emacs-cpp-presets-test--with-project
      `(("CMakePresets.json" . ,emacs-cpp-presets-test--presets))
    (let* ((project (cons 'transient root))
           (warning-minimum-log-level :emergency)
           (dir (expand-file-name "build/debug" root))
           (patched (emacs-cpp-presets-test--fake-clangd
                     root "patched" "  --navigation-from-index - Answer ...
  --header-flags-from-index - Compile ..."))
           ;; pkgrel 2: navigation only.
           (older (emacs-cpp-presets-test--fake-clangd
                   root "older" "  --navigation-from-index - Answer ..."))
           (plain (emacs-cpp-presets-test--fake-clangd root "plain" "  --background-index"))
           (emacs-cpp-presets--navigation-support nil))
      (make-directory dir t)
      (write-region "[{\"file\": \"a.cc\", \"command\": \"c++ -std=c++20 -c a.cc\"}]"
                    nil (expand-file-name "compile_commands.json" dir))
      (let ((emacs-cpp-clangd-program patched))
        (should (equal (emacs-cpp-presets-clangd-contact nil project)
                       (list patched (concat "--compile-commands-dir=" dir)
                             "--rename-file-limit=0"
                             "--navigation-from-index" "--header-flags-from-index"
                             :initializationOptions '(:clangdFileStatus t)))))
      ;; An older patched build, not the patched build, or not there: refused,
      ;; no silent system clangd and no silently missing flag.
      (let ((emacs-cpp-clangd-program older))
        (should-error (emacs-cpp-presets-clangd-contact nil project) :type 'user-error))
      (let ((emacs-cpp-clangd-program plain))
        (should-error (emacs-cpp-presets-clangd-contact nil project) :type 'user-error))
      (let ((emacs-cpp-clangd-program (expand-file-name "missing" root)))
        (should-error (emacs-cpp-presets-clangd-contact nil project) :type 'user-error)))))

(ert-deftest emacs-cpp-presets-build-commands-follow-the-active-preset ()
  "D-035: configure, build and test the active preset's build directory."
  (emacs-cpp-presets-test--with-project
      `(("CMakePresets.json" . ,emacs-cpp-presets-test--presets))
    (let ((project-find-functions (list (lambda (_dir) (cons 'transient root))))
          (default-directory (expand-file-name "src/" root)))
      (should (equal (emacs-cpp-presets-configure-command) "cmake --preset debug"))
      (should (equal (emacs-cpp-presets-compile-command) "cmake --build build/debug"))
      (should (equal (emacs-cpp-presets-test-command)
                     "ctest --test-dir build/debug --output-on-failure"))
      ;; A switch of the active preset changes the next command.
      (emacs-cpp-presets--store root "release")
      (should (equal (emacs-cpp-presets-compile-command) "cmake --build out/base-Ninja"))
      (should (equal (emacs-cpp-presets-configure-command) "cmake --preset release"))))
  ;; Outside any project: an error, not a guess.
  (let ((project-find-functions nil))
    (should-error (emacs-cpp-presets-compile-command) :type 'user-error)))

(defconst emacs-cpp-presets-test--file-api
  (expand-file-name "fixtures/file-api/cmake-4.3"
                    (file-name-directory (or load-file-name buffer-file-name)))
  "A CMake 4.3 file API reply: executables b_x, main, plain; shared library s.")

(ert-deftest emacs-cpp-presets-build-target ()
  "D-272: `C-c p c b' offers the file API's targets with their types, the last
pick first, and builds the one picked from the root, the project's buffers saved."
  (emacs-cpp-presets-test--with-project
      `(("CMakePresets.json" . ,emacs-cpp-presets-test--presets))
    (let ((project-find-functions (list (lambda (_dir) (cons 'transient root))))
          (default-directory (expand-file-name "src/" root))
          (dir (expand-file-name "build/debug" root)))
      ;; No reply: refused naming the configure command; the query is written.
      (should (string-match-p "configure the preset"
                              (cadr (should-error
                                     (call-interactively #'emacs-cpp-presets-build-target)
                                     :type 'user-error))))
      (should (file-exists-p (expand-file-name ".cmake/api/v1/query/codemodel-v2" dir)))
      (let ((reply (expand-file-name ".cmake/api/v1/reply/" dir)))
        (make-directory reply t)
        (dolist (file (directory-files emacs-cpp-presets-test--file-api t "\\.json\\'"))
          (copy-file file reply)))
      (should (equal (emacs-cpp-presets-build-target-command "build/my debug" "b_x")
                     "cmake --build build/my\\ debug --target b_x"))
      (require 'compile)                  ; the command loads it; mocked below
      (let (offered default prompt run saved)
        (cl-letf (((symbol-function 'completing-read)
                   (lambda (text collection &rest args)
                     (setq prompt text offered collection default (nth 4 args))
                     "s"))
                  ((symbol-function 'save-some-buffers)
                   (lambda (_arg predicate) (setq saved predicate)))
                  ((symbol-function 'compile)
                   (lambda (command &rest _) (setq run (list default-directory command)))))
          (let ((emacs-cpp-presets--target-history '("gone" "plain")))
            (call-interactively #'emacs-cpp-presets-build-target))
          (should (string-prefix-p "Build target in " prompt))
          (should (equal (all-completions "" offered) '("b_x" "main" "plain" "s")))
          (let ((annotate (completion-metadata-get (completion-metadata "" offered nil)
                                                   'annotation-function)))
            (should (equal (string-trim (funcall annotate "s")) "shared library"))
            (should (equal (string-trim (funcall annotate "main")) "executable")))
          ;; The last pick that still exists is the default.
          (should (equal default "plain"))
          (should (equal run (list root "cmake --build build/debug --target s")))
          ;; Saved: the project's file buffers, no other.
          (with-temp-buffer
            (setq buffer-file-name (expand-file-name "src/a.cc" root))
            (should (funcall saved))
            (setq buffer-file-name (expand-file-name "elsewhere.cc"
                                                     temporary-file-directory))
            (should-not (funcall saved))
            (setq buffer-file-name nil)))
        ;; A reply without targets.
        (let ((reply (expand-file-name ".cmake/api/v1/reply" dir)))
          (dolist (file (directory-files reply t "\\`index-"))
            (delete-file file))
          (write-region "{\"objects\": [{\"kind\": \"codemodel\", \"version\": {\"major\": 2,
  \"minor\": 7}, \"jsonFile\": \"codemodel-v2-x.json\"}]}" nil
                        (expand-file-name "index-2026-01-01T00-00-00-0000.json" reply))
          (write-region "{\"paths\": {\"source\": \".\"}, \"configurations\":
  [{\"name\": \"Debug\", \"targets\": []}]}" nil
                        (expand-file-name "codemodel-v2-x.json" reply))
          (should (string-match-p "has no target"
                                  (cadr (should-error
                                         (call-interactively
                                          #'emacs-cpp-presets-build-target)
                                         :type 'user-error)))))))))

(provide 'emacs-cpp-presets-test)
;;; emacs-cpp-presets-test.el ends here
