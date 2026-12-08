;;; emacs-cpp-checks-test.el --- Every check of the machine, and make doctor  -*- lexical-binding: t; -*-

;;; Commentary:

;; D-260, DESIGN 5.1: each check of lisp/emacs-cpp-checks.el met and missed, on
;; stubs (a temporary directory, a stub program on a bound `exec-path'); the list
;; the doctor runs, every entry's arguments as the loaded configuration gives
;; them; scripts/doctor.el in this Emacs on stub checks, and in a child Emacs over
;; an empty HOME (exit 1, every check of this platform on a line).

;;; Code:

(require 'ert)
(require 'init-test)
(require 'emacs-cpp-checks)

(defmacro emacs-cpp-checks-test--with-dir (var &rest body)
  "Bind VAR to a new temporary directory (with a slash) for BODY, then delete it."
  (declare (indent 1))
  `(let ((,var (file-name-as-directory (make-temp-file "emacs-cpp-checks" t))))
     (unwind-protect (progn ,@body)
       (delete-directory ,var t))))

(defun emacs-cpp-checks-test--program (dir name &optional script)
  "Write an executable NAME in DIR running SCRIPT (sh; default exit 0); return it."
  (let ((file (expand-file-name name dir)))
    (write-region (concat "#!/bin/sh\n" (or script "exit 0") "\n") nil file)
    (set-file-modes file #o755)
    file))

(ert-deftest emacs-cpp-checks-or-error-and-user-error ()
  "D-260: a startup miss is an `error', a miss on use a `user-error', both with
the \"emacs-cpp: \" prefix; a met check returns nil; an unknown name is an error."
  (should-not (emacs-cpp-check-or-error 'platform 'darwin))
  (let ((err (should-error (emacs-cpp-check-or-error 'platform 'ms-dos))))
    (should (eq (car err) 'error))
    (should (equal (cadr err) "emacs-cpp: no defaults file for platform ms-dos (D-055)")))
  (let ((err (should-error (emacs-cpp-check-or-user-error 'platform 'ms-dos)
                           :type 'user-error)))
    (should (string-prefix-p "emacs-cpp: no defaults file" (cadr err))))
  (should-error (emacs-cpp-check-or-error 'emacs-cpp-no-such-check)))

(ert-deftest emacs-cpp-checks-repository ()
  "D-260: lib/load-path.el and the vendored manuals, written by `make packages';
the platforms with a defaults file (D-055)."
  (emacs-cpp-checks-test--with-dir root
    (should (string-match-p "lib/load-path.el is missing; run .make packages. in"
                            (emacs-cpp-check-packages root)))
    (make-directory (expand-file-name "lib/info" root) t)
    (write-region "" nil (expand-file-name "lib/load-path.el" root))
    (should-not (emacs-cpp-check-packages root))
    (let ((info (expand-file-name "lib/info" root)))
      (should (string-match-p "lib/info/dir; run .make packages. in .*(D-039)\\'"
                              (emacs-cpp-check-info-manuals info root)))
      (write-region "" nil (expand-file-name "dir" info))
      (should-not (emacs-cpp-check-info-manuals info root))))
  (should-not (emacs-cpp-check-platform 'gnu/linux))
  (should-not (emacs-cpp-check-platform 'darwin))
  (should (emacs-cpp-check-platform 'windows-nt)))

(ert-deftest emacs-cpp-checks-programs-on-exec-path ()
  "D-260: each program looked up on `exec-path' is found when there, and its
miss names the program and the fix."
  (emacs-cpp-checks-test--with-dir dir
    (let ((exec-path (list dir)))
      (should (equal (emacs-cpp-check-fd)
                     "fd is not on exec-path; projectile lists projects with it (D-183)"))
      (should (string-match-p "\\`rg is not on exec-path"
                              (emacs-cpp-check-search-program 'ripgrep)))
      (should (string-match-p "the Python language server ty is not on exec-path; \
install it with .sudo pacman -S ty. (D-140)"
                              (emacs-cpp-check-python-server "ty" "sudo pacman -S ty")))
      (should (string-match-p "\\`gdb-preset needs gdb, which is not installed \
(Apple silicon has none); use lldb-preset"
                              (emacs-cpp-check-gdb "gdb" 'darwin)))
      (should (string-match-p "not installed; use"
                              (emacs-cpp-check-gdb "gdb" 'gnu/linux)))
      (should (string-match-p "\\`.claude. is not on PATH; install Claude Code"
                              (emacs-cpp-check-claude "claude")))
      (should (equal (emacs-cpp-check-pandoc "sudo port install pandoc")
                     "pandoc is not on exec-path; install: sudo port install pandoc \
(D-184, D-204)"))
      (should (string-match-p "\\`xelatex is not on exec-path; install: X (D-184)"
                              (emacs-cpp-check-pdf-engine "xelatex" "X")))
      (should (string-match-p "\\`open, which opens the PDF outside Emacs, is not"
                              (emacs-cpp-check-pdf-opener "open")))
      (should (string-match-p "\\`clang-move not found on exec-path; it comes with clang"
                              (emacs-cpp-check-clang-tool "clang-move" nil)))
      (dolist (name '("fd" "rg" "ty" "gdb" "claude" "pandoc" "xelatex" "open"
                      "clang-move"))
        (emacs-cpp-checks-test--program dir name))
      (should-not (emacs-cpp-check-fd))
      (should-not (emacs-cpp-check-search-program 'ripgrep))
      (should-not (emacs-cpp-check-python-server "ty" "sudo pacman -S ty"))
      (should-not (emacs-cpp-check-gdb "gdb" 'gnu/linux))
      (should-not (emacs-cpp-check-claude "claude"))
      (should-not (emacs-cpp-check-pandoc "X"))
      (should-not (emacs-cpp-check-pdf-engine "xelatex" "X"))
      (should-not (emacs-cpp-check-pdf-opener "open"))
      (should-not (emacs-cpp-check-clang-tool "clang-move" nil))
      (should (equal (emacs-cpp-checks-clang-tool-file "clang-move" nil)
                     (expand-file-name "clang-move" dir))))))

(ert-deftest emacs-cpp-checks-programs-at-a-path ()
  "D-260: the programs named by a file name: clang tools in the platform's
directory (D-094), lldb-dap (D-051), the patched clang-change-namespace (D-097)
and clang-move (D-280)."
  (emacs-cpp-checks-test--with-dir dir
    (let ((exec-path nil))
      (should (string-match-p (concat "\\`clang-tidy not found in " (regexp-quote dir))
                              (emacs-cpp-check-clang-tool "clang-tidy" dir)))
      (emacs-cpp-checks-test--program dir "clang-tidy")
      (should-not (emacs-cpp-check-clang-tool "clang-tidy" dir))
      (let ((lldb (expand-file-name "lldb-dap" dir)))
        (should (string-match-p "lldb-dap at .*; install the lldb-23 port and run \
.sudo port select --set lldb mp-lldb-23., or set emacs-cpp-debug-lldb-dap-program"
                                (emacs-cpp-check-lldb-dap lldb 'darwin)))
        (should (string-match-p "; install the lldb package, or set"
                                (emacs-cpp-check-lldb-dap "lldb-dap" 'gnu/linux)))
        (emacs-cpp-checks-test--program dir "lldb-dap")
        (should-not (emacs-cpp-check-lldb-dap lldb 'darwin))
        (should (equal (emacs-cpp-checks-lldb-dap-file lldb) lldb)))
      (let ((namespace (expand-file-name "clang-change-namespace" dir)))
        (should (string-match-p "clang-change-namespace not found; it comes with the \
clangd-index-nav package: make clangd, then make clangd-install on the Mac, make clangd \
MAKEPKG_FLAGS=-si on Arch; or set .emacs-cpp-namespace-program. (D-097, D-283)"
                                (emacs-cpp-check-change-namespace namespace)))
        (emacs-cpp-checks-test--program dir "clang-change-namespace")
        (should-not (emacs-cpp-check-change-namespace namespace)))
      (let ((move (expand-file-name "clang-move" dir)))
        (should (string-match-p "clang-move not found; it comes with the \
clangd-index-nav package: .*; or set .emacs-cpp-move-program. (D-280, D-283)"
                                (emacs-cpp-check-move move)))
        (emacs-cpp-checks-test--program dir "clang-move")
        (should-not (emacs-cpp-check-move move))))))

(ert-deftest emacs-cpp-checks-fswatch ()
  "D-127, D-109: no program, a program without `--queue-limit', the patched one."
  (emacs-cpp-checks-test--with-dir dir
    (let ((fswatch (expand-file-name "fswatch" dir)))
      (should (string-match-p "\\`no fswatch at .*fswatch; build packaging/fswatch-no-loss"
                              (emacs-cpp-check-fswatch fswatch)))
      (should (string-match-p "\\`no fswatch at nil" (emacs-cpp-check-fswatch nil)))
      (emacs-cpp-checks-test--program dir "fswatch")
      (should (string-match-p "is not the patched fswatch (no --queue-limit)"
                              (emacs-cpp-check-fswatch fswatch)))
      (emacs-cpp-checks-test--program dir "fswatch" "# --queue-limit\nexit 0")
      (should-not (emacs-cpp-check-fswatch fswatch)))))

(ert-deftest emacs-cpp-checks-clangd ()
  "D-026, D-260: at use nil (the system clangd) passes; a program that is not
executable or lacks a patched flag does not.  The doctor also refuses nil."
  (emacs-cpp-checks-test--with-dir dir
    (let ((clangd (expand-file-name "clangd" dir))
          (none (lambda (_) nil)))
      (should-not (emacs-cpp-check-clangd-program nil none))
      (should (string-match-p "\\`emacs-cpp-clangd-program .* is not executable"
                              (emacs-cpp-check-clangd-program clangd none)))
      (emacs-cpp-checks-test--program dir "clangd" "echo --navigation-from-index")
      (should (equal (emacs-cpp-checks-clangd-missing-flags clangd)
                     '("--header-flags-from-index")))
      (should (string-match-p "lacks --header-flags-from-index; it is not the current \
patched clangd"
                              (emacs-cpp-check-clangd-patched clangd)))
      (should-not (emacs-cpp-check-clangd-program clangd none))
      (emacs-cpp-checks-test--program
       dir "clangd" "echo --navigation-from-index --header-flags-from-index")
      (should-not (emacs-cpp-check-clangd-patched clangd))
      (emacs-cpp-checks-test--program dir "clangd" "exit 1")
      (should (equal (emacs-cpp-checks-clangd-missing-flags clangd)
                     emacs-cpp-checks-clangd-patched-flags))
      (should (string-match-p "\\`emacs-cpp-clangd-program is nil, so eglot starts"
                              (emacs-cpp-check-clangd-patched nil))))))

(ert-deftest emacs-cpp-checks-emacs-features ()
  "D-008, D-045, D-210: the grammars and SVG, met on this Emacs; a miss names the
grammar's package."
  (should-not (emacs-cpp-check-cpp-grammar))
  (should-not (emacs-cpp-check-python-grammar))
  (should-not (emacs-cpp-check-svg))
  (cl-letf (((symbol-function 'treesit-language-available-p) #'ignore)
            ((symbol-function 'image-type-available-p) #'ignore))
    (should (equal (emacs-cpp-check-cpp-grammar)
                   "tree-sitter C++ grammar missing; install tree-sitter-cpp (D-008)"))
    (should (equal (emacs-cpp-check-python-grammar)
                   "tree-sitter Python grammar missing; install tree-sitter-python \
(D-045)"))
    (should (string-match-p "cannot draw SVG images" (emacs-cpp-check-svg)))))

(ert-deftest emacs-cpp-checks-cmake-mode ()
  "D-013, D-050: each platform's directory; an unknown platform; the file missing."
  (should (equal (emacs-cpp-checks-cmake-mode-directory 'darwin)
                 "/opt/local/share/emacs/site-lisp"))
  (should-not (emacs-cpp-checks-cmake-mode-directory 'windows-nt))
  (should (equal (emacs-cpp-check-cmake-mode 'windows-nt)
                 "no cmake-mode directory known for windows-nt (D-050)"))
  (emacs-cpp-checks-test--with-dir dir
    (cl-letf (((symbol-function 'emacs-cpp-checks-cmake-mode-directory)
               (lambda (_) dir)))
      (should (string-match-p "; install the cmake port (D-013)\\'"
                              (emacs-cpp-check-cmake-mode 'darwin)))
      (should (string-match-p "; install the cmake package (D-013)\\'"
                              (emacs-cpp-check-cmake-mode 'gnu/linux)))
      (write-region "" nil (expand-file-name "cmake-mode.el" dir))
      (should-not (emacs-cpp-check-cmake-mode 'darwin)))))

(ert-deftest emacs-cpp-checks-toolbar-icons ()
  "D-210: one missing icon is named as before; several are listed."
  (emacs-cpp-checks-test--with-dir dir
    (write-region "" nil (expand-file-name "a.svg" dir))
    (should-not (emacs-cpp-check-toolbar-icons dir '("a")))
    (should (string-match-p (concat "\\`the tool bar.s icon " (regexp-quote dir)
                                    "b\\.svg is missing (D-210)\\'")
                            (emacs-cpp-check-toolbar-icons dir '("a" "b"))))
    (should (string-match-p "\\`the tool bar.s icons .*b.svg, .*c.svg are missing"
                            (emacs-cpp-check-toolbar-icons dir '("b" "c"))))))

(ert-deftest emacs-cpp-checks-epdfinfo ()
  "D-199: a server that does not run names `make epdfinfo'."
  (init-test--load)
  (require 'pdf-info)
  (emacs-cpp-checks-test--with-dir dir
    (should (string-match-p "\\`pdf-tools. server does not run: .*; run .make \
epdfinfo. in /r (D-199)\\'"
                            (emacs-cpp-check-epdfinfo (expand-file-name "epdfinfo" dir)
                                                      "/r")))))

(ert-deftest emacs-cpp-checks-custom-file-and-default-face ()
  "D-220, D-260: the values and faces a custom file saves, read without applying
them; a saved `default' face with colours, in both spec shapes, is named."
  (emacs-cpp-checks-test--with-dir dir
    (let ((file (expand-file-name "custom.el" dir)))
      (should-not (emacs-cpp-checks-custom-saved file))
      (write-region "(custom-set-variables
 '(emacs-cpp-checks-test--never-set \"/opt/x\")
 '(emacs-cpp-checks-test--list '(a b)))
(custom-set-faces
 '(default ((t (:background \"black\" :height 120)))))\n" nil file)
      (let ((saved (emacs-cpp-checks-custom-saved file)))
        (should (equal (plist-get saved :variables)
                       '((emacs-cpp-checks-test--never-set . "/opt/x")
                         (emacs-cpp-checks-test--list a b))))
        (should-not (boundp 'emacs-cpp-checks-test--never-set))
        (should (string-match-p "in .*custom.el sets :background.  A face saved there"
                                (emacs-cpp-check-default-face
                                 (cdr (assq 'default (plist-get saved :faces))) file))))
      (should (string-match-p "sets :foreground, :inverse-video\\. .*remove them"
                              (emacs-cpp-check-default-face
                               '((t :inverse-video t :foreground "red")) file)))
      (should-not (emacs-cpp-check-default-face '((t (:height 120))) file))
      (should-not (emacs-cpp-check-default-face nil file)))))

(ert-deftest emacs-cpp-checks-setting ()
  "D-260: a setting's value as the configuration has it: bound, else saved in
`custom-file', else read from its module without loading it."
  (emacs-cpp-checks-test--with-dir dir
    (make-directory (expand-file-name "lisp" dir))
    (write-region "(defcustom emacs-cpp-checks-test--option (concat \"x\" \"y\")
  \"Doc.\")\n" nil (expand-file-name "lisp/m.el" dir))
    (write-region "(custom-set-variables '(emacs-cpp-checks-test--saved 7))\n" nil
                  (expand-file-name "custom.el" dir))
    (let ((emacs-cpp-root dir)
          (custom-file (expand-file-name "custom.el" dir))
          (emacs-cpp-checks--custom nil))
      (should (equal (emacs-cpp-checks-setting 'emacs-cpp-checks-test--option "m.el")
                     "xy"))
      (should-not (boundp 'emacs-cpp-checks-test--option))
      (should (equal (emacs-cpp-checks-setting 'emacs-cpp-checks-test--saved "m.el") 7))
      (should (equal (emacs-cpp-checks-setting 'emacs-cpp-root "m.el") dir))
      (should-error (emacs-cpp-checks-setting 'emacs-cpp-checks-test--absent "m.el")))))

(ert-deftest emacs-cpp-checks-shadowing-and-links ()
  "D-260, D-003: a shadowing init file is named with its fix; the two links must
lead to the repository's files, and each miss says how to make it."
  (emacs-cpp-checks-test--with-dir home
    (let ((emacs-dir (expand-file-name ".emacs.d/" home))
          (root (expand-file-name "repo/" home)))
      (should-not (emacs-cpp-check-shadowing-init home emacs-dir))
      (write-region "" nil (expand-file-name ".emacs" home))
      (should (string-match-p "\\`Emacs loads .*\\.emacs instead of ~/.emacs.d/init.el, \
so this configuration does not run\\.  Move it aside and restart Emacs: mv "
                              (emacs-cpp-check-shadowing-init home emacs-dir)))
      (make-directory root)
      (dolist (name '("init.el" "early-init.el"))
        (write-region "" nil (expand-file-name name root)))
      (should (string-match-p "init.el is not a link to .*; mkdir -p .*\\.emacs\\.d, then \
ln -s "
                              (emacs-cpp-check-links emacs-dir root)))
      (make-directory emacs-dir)
      (make-symbolic-link (expand-file-name "init.el" root)
                          (expand-file-name "init.el" emacs-dir))
      (write-region "" nil (expand-file-name "early-init.el" emacs-dir))
      (let ((message (emacs-cpp-check-links emacs-dir root)))
        (should-not (string-match-p "/init.el is not" message))
        (should (string-match-p "early-init.el is not a link to .*; move it aside \
(mv .*early-init.el .*early-init.el.retired), then ln -s "
                                message)))
      (delete-file (expand-file-name "early-init.el" emacs-dir))
      (make-symbolic-link (expand-file-name "early-init.el" root)
                          (expand-file-name "early-init.el" emacs-dir))
      (should-not (emacs-cpp-check-links emacs-dir root)))))

(ert-deftest emacs-cpp-checks-list-runs-in-the-configuration ()
  "D-260: every entry names a check; its arguments, as the loaded configuration
gives them, make the check return nil or a message (none signals)."
  (init-test--load)
  (require 'pdf-info)
  (dolist (entry emacs-cpp-checks)
    (let ((function (emacs-cpp-checks--function (car entry)))
          (args (plist-get (cdr entry) :args)))
      (should (functionp args))
      (dolist (item (or (plist-get (cdr entry) :each) '(nil)))
        (let ((result (apply function (if item (funcall args item) (funcall args)))))
          (should (or (null result) (stringp result))))))))

;; Stub checks for the doctor's own tests.
(defun emacs-cpp-check-test-pass () "A stub check, met." nil)
(defun emacs-cpp-check-test-fail (what) "A stub check, missing WHAT." (format "no %s" what))

(ert-deftest emacs-cpp-checks-doctor-run ()
  "D-260: a line per check (ok, FAIL with the message, warn; another platform's
check none), the counts, and the number of failures returned."
  (load (expand-file-name "scripts/doctor.el" build-packages-root) nil t)
  (let* (failures
         (output
          (with-output-to-string
            (setq failures
                  (emacs-cpp-doctor-run
                   `((test-pass :args ,(lambda () nil))
                     (test-fail :args ,(lambda () (list "x\ny")))
                     (test-fail :severity warning :args ,(lambda () (list "z")))
                     (test-fail :platform emacs-cpp-no-such-platform
                                :args ,(lambda () (list "w")))
                     (test-fail :each ("a" "b") :args ,(lambda (item) (list item)))))))))
    (should (equal failures 3))
    (should (equal output "ok test-pass
FAIL test-fail: no x
    y
warn test-fail: no z
FAIL test-fail a: no a
FAIL test-fail b: no b

1 ok, 3 FAIL, 1 warn, 0 skipped
"))))

(ert-deftest emacs-cpp-checks-doctor-skips-what-needs-packages ()
  "D-260, T-237: before `make packages' (no lib/load-path.el) a check that needs a
package is skipped with the fix named, and counted; nothing fails for it."
  (load (expand-file-name "scripts/doctor.el" build-packages-root) nil t)
  (let* (failures
         (output
          (cl-letf (((symbol-function 'emacs-cpp-doctor--packages) #'ignore))
            (with-output-to-string
              (setq failures
                    (emacs-cpp-doctor-run
                     `((test-pass :args ,(lambda () nil))
                       (test-fail :needs emacs-cpp-no-such-package
                                  :args ,(lambda () (list "v"))))))))))
    (should (equal failures 0))
    (should (equal output "ok test-pass
skipped test-fail: needs `make packages'

1 ok, 0 FAIL, 0 warn, 1 skipped
"))))

(ert-deftest emacs-cpp-checks-doctor-exit-status ()
  "D-260, T-237: `make doctor's command exits 0 when every check is met, 1 when
one fails (stub checks in a child Emacs over an empty HOME)."
  (emacs-cpp-checks-test--with-dir home
    (dolist (case '((test-pass . 0) (test-fail . 1)))
      (let* ((process-environment (cons (concat "HOME=" home) process-environment))
             (output
              (with-temp-buffer
                (list (call-process
                       (expand-file-name invocation-name invocation-directory)
                       nil t nil "-Q" "--batch" "-l"
                       (expand-file-name "scripts/doctor.el" build-packages-root)
                       "--eval"
                       (format "(progn (defun emacs-cpp-check-test-pass () nil)
  (defun emacs-cpp-check-test-fail () \"no x\")
  (setq emacs-cpp-checks '((%s :args ignore))))" (car case))
                       "-f" "emacs-cpp-doctor-batch")
                      (buffer-string)))))
        (should (equal (car output) (cdr case)))
        (should (string-match-p (if (eql (cdr case) 0)
                                    "^1 ok, 0 FAIL, 0 warn, 0 skipped$"
                                  "^0 ok, 1 FAIL, 0 warn, 0 skipped$")
                                (cadr output)))))))

(ert-deftest emacs-cpp-checks-doctor-in-a-child-emacs ()
  "D-260: `make doctor's command over an empty HOME: exit 1, the links failing
with their fix, a line for every check of this platform."
  (emacs-cpp-checks-test--with-dir home
    (let* ((process-environment (cons (concat "HOME=" home) process-environment))
           (output (with-temp-buffer
                     (list (call-process
                            (expand-file-name invocation-name invocation-directory)
                            nil t nil "-Q" "--batch" "-l"
                            (expand-file-name "scripts/doctor.el" build-packages-root)
                            "-f" "emacs-cpp-doctor-batch")
                           (buffer-string))))
           (lines (split-string (cadr output) "\n" t)))
      (should (equal (car output) 1))
      (should (member "ok shadowing-init" lines))
      (should (seq-find (lambda (line) (string-prefix-p "FAIL links: " line)) lines))
      (should (seq-find (lambda (line)
                          (string-prefix-p "FAIL clangd-patched: emacs-cpp-clangd-program \
is nil" line))
                        lines))
      (dolist (entry emacs-cpp-checks)
        (let ((platform (plist-get (cdr entry) :platform)))
          (when (or (null platform) (eq platform system-type))
            (should (seq-find (lambda (line)
                                (string-match-p
                                 (format "\\`[a-zA-Z]+ %s\\b" (car entry)) line))
                              lines))))))))

(provide 'emacs-cpp-checks-test)
;;; emacs-cpp-checks-test.el ends here
