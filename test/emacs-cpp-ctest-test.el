;;; emacs-cpp-ctest-test.el --- CTest's tests one at a time  -*- lexical-binding: t; -*-

;;; Commentary:

;; D-261, DESIGN 8.1: on a stub CMake project configured and built with the real
;; cmake and ctest: the listing, the exact name filter (`a.one' is not `aXone'), the
;; current file's tests through the file API, the refusals before a build, for files
;; no test runs and for a rerun before any failure, the failed tests run again, the
;; debug configuration (its program named through a link too) and the keys.  Needs
;; cmake, ctest and ninja.

;;; Code:

(require 'ert)
(require 'init-test)
(require 'init-debug-test)
(require 'emacs-cpp-ctest)

(defconst emacs-cpp-ctest-test--files
  `(("CMakeLists.txt" . "cmake_minimum_required(VERSION 3.28)
project(toy CXX)
enable_testing()
add_library(lib src/lib.cc src/lib.h)
add_executable(test_a test/a.cc)
target_link_libraries(test_a lib)
add_test(NAME a.one COMMAND test_a --x 1 WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}/test)
add_subdirectory(sub)
add_test(NAME aXone COMMAND test_b)
set_tests_properties(aXone PROPERTIES ENVIRONMENT \"X=1\")
")
    ("sub/CMakeLists.txt" . "add_executable(test_b b.cc)
add_test(NAME b COMMAND test_b)
")
    ("CMakePresets.json" . ,init-debug-test--presets)
    ("src/lib.cc" . "int f() { return 1; }\n")
    ("src/lib.h" . "int f();\n")
    ("src/notes.cc" . "int unused() { return 0; }\n")
    ("test/a.cc" . "#include \"../src/lib.h\"\nint main() { return f() - 1; }\n")
    ("sub/b.cc" . "int main() { return 1; }\n"))
  "A library, test_a (test `a.one', its own working directory) and test_b (tests
`b' from a subdirectory, failing, and `aXone' with an environment).")

(defun emacs-cpp-ctest-test--shell (command)
  "Run COMMAND in `default-directory'; return its output."
  (with-temp-buffer
    (call-process-shell-command command nil t)
    (buffer-string)))

(ert-deftest emacs-cpp-ctest-name-filter-and-commands ()
  "D-261: an exact name filter, every CMake regular-expression character escaped;
the commands run from the root over the build directory relative to it."
  (should (equal (emacs-cpp-ctest-name-regexp '("a.one")) "^a\\.one$"))
  (should (equal (emacs-cpp-ctest-name-regexp '("x(1)" "b|c" "d[e]"))
                 "^(x\\(1\\)|b\\|c|d\\[e\\])$"))
  (should (equal (emacs-cpp-ctest-command "build/debug" '("a.one"))
                 (concat "ctest --test-dir build/debug -R "
                         (shell-quote-argument "^a\\.one$") " --output-on-failure")))
  (should (equal (emacs-cpp-ctest-command "build/debug")
                 "ctest --test-dir build/debug --rerun-failed --output-on-failure")))

(ert-deftest emacs-cpp-ctest-stub-project ()
  "D-261: listing, a file's tests, the refusals, a run of one test, the failed
ones again, and the debug configuration, on a project built with cmake."
  (init-test--load)
  (init-debug-test--with-project emacs-cpp-ctest-test--files
    (let ((dir (expand-file-name "build/debug" root)))
      (should-error (emacs-cpp-ctest-tests dir) :type 'user-error)
      (should (eql 0 (call-process-shell-command
                      (emacs-cpp-presets-configure-command))))
      ;; Not built yet: listed without a program, so neither a file's tests nor a
      ;; debug session can be found.
      (let ((tests (emacs-cpp-ctest-tests dir)))
        (should (equal (mapcar (lambda (test) (plist-get test :name)) tests)
                       '("a.one" "aXone" "b")))
        (should-not (plist-get (car tests) :command))
        (should (string-match-p "not built yet"
                                (cadr (should-error
                                       (emacs-cpp-ctest-debug-command
                                        'lldb-preset (car tests))
                                       :type 'user-error)))))
      (should (string-match-p "not built yet"
                              (cadr (should-error
                                     (emacs-cpp-ctest-file-tests
                                      (expand-file-name "test/a.cc" root) dir)
                                     :type 'user-error))))
      (should (eql 0 (call-process "cmake" nil nil nil "--build" "build/debug")))
      (let* ((tests (emacs-cpp-ctest-tests dir))
             (a (car tests)))
        (should (equal (plist-get a :command)
                       (list (expand-file-name "test_a" dir) "--x" "1")))
        (should (equal (file-truename (plist-get a :directory))
                       (expand-file-name "test" root)))
        (should (equal (file-truename (plist-get (nth 2 tests) :directory))
                       (expand-file-name "sub" dir)))
        (should (equal (emacs-cpp-ctest-debug-command 'lldb-preset a)
                       (list 'lldb-preset
                             :program (expand-file-name "test_a" dir)
                             :args ["--x" "1"]
                             :cwd (plist-get a :directory))))
        (should (string-match-p "sets ENVIRONMENT (X=1)"
                                (cadr (should-error
                                       (emacs-cpp-ctest-debug-command
                                        'lldb-preset (cadr tests))
                                       :type 'user-error))))
        ;; ctest may name the program through a link (on macOS CMake records /tmp
        ;; for /private/tmp): its target is still found.
        (make-symbolic-link root (expand-file-name "here" root))
        (should (string-match-p " --target test_a\\'"
                                (emacs-cpp-debug-build-command
                                 root (expand-file-name "here/build/debug/test_a" root)))))
      ;; A file's tests: through its target's program.
      (should (equal (emacs-cpp-ctest-file-tests (expand-file-name "test/a.cc" root) dir)
                     '("a.one")))
      (should (equal (emacs-cpp-ctest-file-tests (expand-file-name "sub/b.cc" root) dir)
                     '("aXone" "b")))
      (should (string-match-p "no test runs lib, the target building lib.h"
                              (cadr (should-error
                                     (emacs-cpp-ctest-file-tests
                                      (expand-file-name "src/lib.h" root) dir)
                                     :type 'user-error))))
      (should (string-match-p "no target in .* lists notes.cc among its sources"
                              (cadr (should-error
                                     (emacs-cpp-ctest-file-tests
                                      (expand-file-name "src/notes.cc" root) dir)
                                     :type 'user-error))))
      ;; One test by its exact name: `a.one', not `aXone'.
      (should (string-match-p "tests passed, 0 tests failed out of 1"
                              (emacs-cpp-ctest-test--shell
                               (emacs-cpp-ctest-command "build/debug" '("a.one")))))
      ;; No failure recorded yet: ctest's --rerun-failed would run every test.
      (should (string-match-p "recorded no failed test"
                              (cadr (should-error (emacs-cpp-ctest-check-failed dir)
                                                  :type 'user-error))))
      ;; The whole suite fails b and aXone; run again, only those two.
      (emacs-cpp-ctest-test--shell "ctest --test-dir build/debug")
      (should-not (emacs-cpp-ctest-check-failed dir))
      (should (string-match-p "2 tests failed out of 2"
                              (emacs-cpp-ctest-test--shell
                               (emacs-cpp-ctest-command "build/debug")))))))

(ert-deftest emacs-cpp-ctest-commands-and-keys ()
  "D-261: the commands pick a test by name and compile the command from the
root; debugging one opens dape's prompt with its configuration; the keys."
  (init-test--load)
  (should (eq (keymap-lookup projectile-command-map "c n") #'emacs-cpp-ctest-run-test))
  (should (eq (keymap-lookup projectile-command-map "c f")
              #'emacs-cpp-ctest-run-file-tests))
  (should (eq (keymap-lookup projectile-command-map "c F")
              #'emacs-cpp-ctest-rerun-failed))
  (require 'dape)
  (should (eq (keymap-lookup dape-global-map "C-t") #'emacs-cpp-debug-test))
  (init-debug-test--with-project emacs-cpp-ctest-test--files
    (should (eql 0 (call-process-shell-command (emacs-cpp-presets-configure-command))))
    (should (eql 0 (call-process "cmake" nil nil nil "--build" "build/debug")))
    (let (compiled prompted)
      (cl-letf (((symbol-function 'completing-read)
                 (lambda (prompt names &rest _)
                   (setq prompted prompt)
                   (should (member "a.one" names))
                   "a.one"))
                ((symbol-function 'compile)
                 (lambda (command &rest _) (setq compiled (cons default-directory command)))))
        (with-current-buffer (find-file-noselect (expand-file-name "test/a.cc" root))
          (emacs-cpp-ctest-run-test)
          (should (equal compiled (cons root (emacs-cpp-ctest-command
                                              "build/debug" '("a.one")))))
          (emacs-cpp-ctest-run-file-tests)
          (should (equal compiled (cons root (emacs-cpp-ctest-command
                                              "build/debug" '("a.one")))))
          (should-error (emacs-cpp-ctest-rerun-failed) :type 'user-error)
          (let ((default-directory root))
            (emacs-cpp-ctest-test--shell "ctest --test-dir build/debug"))
          (emacs-cpp-ctest-rerun-failed)
          (should (equal compiled (cons root (emacs-cpp-ctest-command "build/debug"))))
          (let (configuration)
            (cl-letf (((symbol-function 'dape)
                       (lambda (&rest _)
                         (interactive)
                         (setq configuration dape-command))))
              (emacs-cpp-debug-test))
            (should (equal prompted "Debug test: "))
            (should (equal configuration
                           (list emacs-cpp-debug-default-configuration
                                 :program (expand-file-name "build/debug/test_a" root)
                                 :args ["--x" "1"]
                                 :cwd (file-truename (expand-file-name "test" root)))))))))))

(provide 'emacs-cpp-ctest-test)
;;; emacs-cpp-ctest-test.el ends here
