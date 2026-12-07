;;; emacs-cpp-ctest.el --- emacs-cpp: CTest's tests, one at a time  -*- lexical-binding: t; -*-

;;; Commentary:

;; CTest-level commands (D-261, DESIGN 8.1): no test framework is assumed, as the
;; projects here register plain executables with `add_test'.  The active preset's
;; tests come from `ctest --show-only=json-v1'; a run is ctest with an exact name
;; filter in a compilation buffer, from the project root as `C-c p c t' runs
;; (D-035).  The current file's tests are a join of two listings: the file API's
;; targets that list the file among their sources (D-056), and the tests whose
;; command runs one of their artifacts.  init-project binds the run commands under
;; `C-c p c'; init-debug debugs one test (`C-x C-a C-t') with
;; `emacs-cpp-ctest-debug-command'.

;;; Code:

(require 'compile)
(require 'seq)
(require 'subr-x)
(require 'emacs-cpp-presets)

(defvar emacs-cpp-ctest--history nil
  "Tests picked by name, the last first.")

(defun emacs-cpp-ctest--project ()
  "Return (ROOT DIR) of the current project's active preset.
ROOT is absolute; DIR, the build directory, is relative to ROOT, where the
commands run (D-035)."
  (pcase-let ((`(,root ,_name ,dir) (emacs-cpp-presets--current)))
    (list root dir)))

(defun emacs-cpp-ctest-tests (dir)
  "Return the tests ctest lists in build directory DIR (absolute).
Each is a plist: :name; :command, the program and its arguments, nil while the
program is not built (ctest leaves it out then); :directory, the working
directory (ctest names one for every test); :environment, the test's
ENVIRONMENT property or nil.  Refuses when DIR or its tests are missing."
  (unless (file-directory-p dir)
    (user-error "emacs-cpp: no build directory %s; configure the preset with %s \
\(D-035)" dir (substitute-command-keys "\\[projectile-configure-project]")))
  (let* ((output (with-temp-buffer
                   (let ((status (condition-case err
                                     (call-process "ctest" nil '(t nil) nil
                                                   "--test-dir" dir
                                                   "--show-only=json-v1")
                                   (file-missing
                                    (user-error "emacs-cpp: ctest is not on \
exec-path; it comes with cmake (%s)" (error-message-string err))))))
                     (unless (eql status 0)
                       (user-error "emacs-cpp: ctest --show-only=json-v1 failed in %s \
\(exit %s)" dir status)))
                   (buffer-string)))
         (info (json-parse-string output :object-type 'alist :array-type 'list
                                  :null-object nil :false-object nil))
         (tests (mapcar
                 (lambda (test)
                   (let ((properties (alist-get 'properties test)))
                     (list :name (alist-get 'name test)
                           :command (alist-get 'command test)
                           :directory (emacs-cpp-ctest--property
                                       properties "WORKING_DIRECTORY")
                           :environment (emacs-cpp-ctest--property
                                         properties "ENVIRONMENT"))))
                 (alist-get 'tests info))))
    (unless tests
      (user-error "emacs-cpp: ctest lists no tests in %s; add_test in CMakeLists.txt, \
then configure with %s (D-261)"
                  dir (substitute-command-keys "\\[projectile-configure-project]")))
    tests))

(defun emacs-cpp-ctest--property (properties name)
  "Return the value of the property NAME in ctest's PROPERTIES list, or nil."
  (alist-get 'value (seq-find (lambda (property)
                                (equal (alist-get 'name property) name))
                              properties)))

(defun emacs-cpp-ctest-name-regexp (names)
  "Return the CMake regular expression matching exactly the test NAMES.
Every character CMake's regular expressions give a meaning is escaped."
  (let ((quoted (mapcar (lambda (name)
                          (replace-regexp-in-string "[][\\\\^$.*+?()|]" "\\\\\\&"
                                                    name))
                        names)))
    (if (cdr quoted)
        (concat "^(" (string-join quoted "|") ")$")
      (concat "^" (car quoted) "$"))))

(defun emacs-cpp-ctest-command (dir &optional names)
  "Return the ctest command over build directory DIR, relative to the root.
With NAMES, only those tests (an exact name filter); else the failed ones of
the last run (`--rerun-failed')."
  (concat "ctest --test-dir " (shell-quote-argument dir)
          (if names
              (concat " -R " (shell-quote-argument (emacs-cpp-ctest-name-regexp names)))
            " --rerun-failed")
          " --output-on-failure"))

(defun emacs-cpp-ctest--run (root command)
  "Run COMMAND in a compilation buffer from ROOT."
  (let ((default-directory root))
    (compile command)))

(defun emacs-cpp-ctest-read-test (tests prompt)
  "Ask for one of TESTS by name with PROMPT; return its plist."
  (let* ((names (mapcar (lambda (test) (plist-get test :name)) tests))
         (name (completing-read prompt names nil t nil 'emacs-cpp-ctest--history
                                (seq-find (lambda (old) (member old names))
                                          emacs-cpp-ctest--history))))
    (seq-find (lambda (test) (equal (plist-get test :name) name)) tests)))

(defun emacs-cpp-ctest-run-test ()
  "Run one test of the active preset, picked by name (D-261)."
  (interactive)
  (pcase-let* ((`(,root ,dir) (emacs-cpp-ctest--project))
               (test (emacs-cpp-ctest-read-test
                      (emacs-cpp-ctest-tests (expand-file-name dir root)) "Run test: ")))
    (emacs-cpp-ctest--run root (emacs-cpp-ctest-command
                                dir (list (plist-get test :name))))))

(defun emacs-cpp-ctest-check-failed (dir)
  "Refuse unless ctest has recorded failed tests in build directory DIR.
Without its record `--rerun-failed' runs every test (ctest 3.31); a passing run
leaves the record as it was, so it names the last run that had failures."
  (let ((log (expand-file-name "Testing/Temporary/LastTestsFailed.log" dir)))
    (unless (and (file-exists-p log)
                 (> (file-attribute-size (file-attributes log)) 0))
      (user-error "emacs-cpp: ctest has recorded no failed test in %s (no %s); \
--rerun-failed would run every test" dir (file-name-nondirectory log)))))

(defun emacs-cpp-ctest-rerun-failed ()
  "Run again the tests of the active preset that failed last time (D-261).
Last time is ctest's last run that had failures; without one, refused
\(`emacs-cpp-ctest-check-failed')."
  (interactive)
  (pcase-let ((`(,root ,dir) (emacs-cpp-ctest--project)))
    (emacs-cpp-ctest-check-failed (expand-file-name dir root))
    (emacs-cpp-ctest--run root (emacs-cpp-ctest-command dir))))

(defun emacs-cpp-ctest-file-tests (file dir)
  "Return the names of the tests in build directory DIR that run FILE's code.
A test runs it when its program is the artifact of a target that lists FILE
among its sources (CMake's file API, D-056).  Refuses, naming the reason, when
no target builds FILE, when tests are not built yet, or when no test runs one
of FILE's targets."
  (pcase-let* ((`(,source-dir . ,targets) (emacs-cpp-presets-targets dir))
               (true-file (file-truename file))
               (owners (seq-filter
                        (lambda (target)
                          (seq-some (lambda (source)
                                      (equal (file-truename
                                              (expand-file-name (alist-get 'path source)
                                                                source-dir))
                                             true-file))
                                    (alist-get 'sources target)))
                        targets))
               (artifacts (mapcan (lambda (target)
                                    (mapcar (lambda (artifact)
                                              (file-truename
                                               (expand-file-name (alist-get 'path artifact)
                                                                 dir)))
                                            (alist-get 'artifacts target)))
                                  owners))
               (tests (emacs-cpp-ctest-tests dir))
               (names (seq-keep (lambda (test)
                                  (when-let* ((program (car (plist-get test :command))))
                                    (when (member (file-truename program) artifacts)
                                      (plist-get test :name))))
                                tests)))
    (cond
     (names names)
     ((null owners)
      (user-error "emacs-cpp: no target in %s lists %s among its sources (a header, \
or a file outside the build); no test to run" dir (file-name-nondirectory file)))
     ((seq-some (lambda (test) (null (plist-get test :command))) tests)
      (user-error "emacs-cpp: ctest lists tests without a program in %s: not built \
yet; build with %s, then run again" dir
                  (substitute-command-keys "\\[projectile-compile-project]")))
     (t
      (user-error "emacs-cpp: no test runs %s, the target%s building %s"
                  (mapconcat (lambda (target) (alist-get 'name target)) owners ", ")
                  (if (cdr owners) "s" "") (file-name-nondirectory file))))))

(defun emacs-cpp-ctest-run-file-tests ()
  "Run the tests of the active preset that run the current file's code (D-261)."
  (interactive)
  (let ((file (or buffer-file-name
                  (user-error "emacs-cpp: %s visits no file" (buffer-name)))))
    (pcase-let ((`(,root ,dir) (emacs-cpp-ctest--project)))
      (emacs-cpp-ctest--run root (emacs-cpp-ctest-command
                                  dir (emacs-cpp-ctest-file-tests
                                       file (expand-file-name dir root)))))))

(defun emacs-cpp-ctest-debug-command (configuration test)
  "Return the dape command debugging TEST with CONFIGURATION, a preset's name.
As `dape-command' holds one: (CONFIGURATION :program P :args [..] :cwd W), the
test's own program, arguments and working directory (DESIGN 8.1).  Refuses a
test whose program is not built, or that sets ENVIRONMENT (not passed on)."
  (let ((command (plist-get test :command))
        (name (plist-get test :name)))
    (unless command
      (user-error "emacs-cpp: test %s has no program in ctest's listing: not built \
yet; build with %s" name (substitute-command-keys "\\[projectile-compile-project]")))
    (when-let* ((environment (plist-get test :environment)))
      (user-error "emacs-cpp: test %s sets ENVIRONMENT (%s), which the debug session \
does not pass on (DESIGN 8.1); debug its program with %s instead"
                  name (if (listp environment)
                           (string-join environment " ")
                         environment)
                  (substitute-command-keys "\\[dape]")))
    (list configuration
          :program (car command)
          :args (vconcat (cdr command))
          :cwd (plist-get test :directory))))

(provide 'emacs-cpp-ctest)
;;; emacs-cpp-ctest.el ends here
