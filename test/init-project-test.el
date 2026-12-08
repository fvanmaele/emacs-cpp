;;; init-project-test.el --- Textual find references (C-c p ?)  -*- lexical-binding: t; -*-

;;; Commentary:

;; Tests in the shipped profile (D-081): textual searches run the platform's program,
;; and a missing one stops startup; with patches/projectile/0001 (D-069) `C-c p ?'
;; searches the files projectile lists (tracked and untracked, not git-ignored)
;; with that program.  Without the patch the git-ignored file is found too.  Needs
;; git; ripgrep is tested where it is installed.

;;; Code:

(require 'ert)
(require 'init-test)

(ert-deftest init-project-search-program ()
  "D-081: the platform's search program, checked at startup."
  (init-test--load)
  (should (eq xref-search-program emacs-cpp-default-xref-search-program))
  (should (eq (emacs-cpp-search-program-check 'grep) 'grep))
  (should-error (emacs-cpp-search-program-check 'emacs-cpp-no-such-program)))

(ert-deftest init-project-file-state-out-of-the-project ()
  "D-276: a project file's auto-save file, backup and lock file are named in their
folders under the Emacs directory, by the file's whole path; the folders exist;
lock files stay on."
  (init-test--load)
  (pcase-let* ((`(,auto-saves ,backups ,locks) emacs-cpp-file-state-dirs)
               (file "/work/p/src/main.cc"))
    (dolist (dir emacs-cpp-file-state-dirs)
      (should (file-in-directory-p dir user-emacs-directory))
      (should (file-directory-p dir)))
    (should create-lockfiles)
    (let ((auto-save (with-temp-buffer
                       (setq buffer-file-name file)
                       (prog1 (make-auto-save-file-name)
                         (setq buffer-file-name nil)))))
      (should (file-in-directory-p auto-save auto-saves))
      (should (string-search "work!p!src!main.cc" auto-save)))
    (let ((backup (make-backup-file-name file)))
      (should (file-in-directory-p backup backups))
      (should (string-search "work!p!src!main.cc" backup)))
    (let ((lock (make-lock-file-name file)))
      (should (file-in-directory-p lock locks))
      (should (string-search "work!p!src!main.cc" lock))))
  ;; Written: an edited, auto-saved buffer leaves nothing beside its file.
  (let* ((dir (file-name-as-directory (file-truename (make-temp-file "emacs-cpp-state" t))))
         (file (expand-file-name "a.cc" dir))
         buffer)
    (unwind-protect
        (progn
          (write-region "int a;\n" nil file)
          (setq buffer (find-file-noselect file))
          (with-current-buffer buffer
            (auto-save-mode 1)               ; off in batch Emacs, on interactively
            (goto-char (point-max))
            (insert "int b;\n")
            (do-auto-save t t)
            (should (file-in-directory-p buffer-auto-save-file-name
                                         (nth 0 emacs-cpp-file-state-dirs)))
            (should (file-exists-p buffer-auto-save-file-name))
            (should (file-locked-p file))
            (should (file-symlink-p (make-lock-file-name file))))
          (should (equal (directory-files dir nil "\\`[^.]\\|\\`\\.[^.]") '("a.cc"))))
      (when (buffer-live-p buffer)
        (with-current-buffer buffer (set-buffer-modified-p nil))
        (kill-buffer buffer))
      (delete-directory dir t))))

(ert-deftest init-project-search-keys ()
  "D-135: `C-c p s r' is consult's ripgrep; `C-c p s a' (ag.el, not vendored) is
unbound."
  (init-test--load)
  (should (eq (keymap-lookup projectile-command-map "s r") #'consult-ripgrep))
  (should-not (keymap-lookup projectile-command-map "s a")))

(ert-deftest init-project-build-target-key ()
  "D-272: `C-c p c b' builds one target; `C-c p c c' still builds the preset."
  (init-test--load)
  (should (eq (keymap-lookup projectile-command-map "c b")
              #'emacs-cpp-presets-build-target))
  (should (eq (keymap-lookup projectile-command-map "c c") #'projectile-compile-project)))

(ert-deftest init-project-find-references-searches-project-files ()
  "patches/projectile/0001: `C-c p ?' finds SYMBOL in the files projectile lists."
  (init-test--load)
  (should (eq (keymap-lookup projectile-command-map "?") #'projectile-find-references))
  (let* ((root (file-name-as-directory
                (file-truename (make-temp-file "emacs-cpp-refs" t))))
         (default-directory root))
    (unwind-protect
        (progn
          (make-directory (expand-file-name "sub" root))
          (make-directory (expand-file-name "build" root))
          (write-region "build/\n" nil (expand-file-name ".gitignore" root))
          (write-region "int needle_sym;\n" nil (expand-file-name "a.cc" root))
          (write-region "extern int needle_sym;\n" nil (expand-file-name "sub/b.h" root))
          (write-region "int other;\n" nil (expand-file-name "sub/c.h" root))
          (write-region "int f() { return needle_sym; }\n" nil
                        (expand-file-name "untracked.cc" root))
          (write-region "int needle_sym_copy;\n" nil
                        (expand-file-name "build/generated.cc" root))
          (should (eql 0 (call-process "git" nil nil nil "init" "-q")))
          (should (eql 0 (call-process "git" nil nil nil "add" ".gitignore" "a.cc"
                                       "sub/b.h" "sub/c.h")))
          (let ((buffer (find-file-noselect (expand-file-name "a.cc" root))))
            (unwind-protect
                (with-current-buffer buffer
                  (dolist (program (cons 'grep (and (executable-find "rg") '(ripgrep))))
                    (let ((xref-search-program program)
                          fetcher)
                      (cl-letf (((symbol-function 'xref-show-xrefs)
                                 (lambda (f _display) (setq fetcher f))))
                        (projectile-find-references "needle_sym"))
                      (should (equal (sort (mapcar (lambda (item)
                                                     (file-relative-name
                                                      (xref-location-group
                                                       (xref-item-location item))
                                                      root))
                                                   (funcall fetcher)))
                                     '("a.cc" "sub/b.h" "untracked.cc"))))))
              (kill-buffer buffer))))
      (delete-directory root t))))

(defun init-project-test--git (dir &rest args)
  "Run git with ARGS in DIR; fail the test on a non-zero exit."
  (let ((default-directory dir))
    (should (eql 0 (apply #'call-process "git" nil nil nil
                          "-c" "user.name=test" "-c" "user.email=test@invalid"
                          "-c" "protocol.file.allow=always" args)))))

(ert-deftest init-project-files-once-with-submodules ()
  "D-183: one fd over the root lists a git project, its submodules included, each
file once; projectile's per-submodule pass is off.  Untracked files are listed,
ignored ones (the root's rules and the submodule's own) are not."
  (init-test--load)
  (should (equal projectile-fd-executable "fd"))
  (should projectile-git-use-fd)
  (should-not projectile-git-submodule-command)
  (let* ((top (file-name-as-directory
               (file-truename (make-temp-file "emacs-cpp-subs" t))))
         (upstream (expand-file-name "upstream/" top))
         (root (expand-file-name "root/" top))
         (projectile-enable-caching nil))
    (unwind-protect
        (cl-flet ((write (dir rel)
                    (let ((file (expand-file-name rel dir)))
                      (make-directory (file-name-directory file) t)
                      (write-region (concat rel "\n") nil file))))
          (write upstream "b.cc")
          (write-region "*.tmp\n" nil (expand-file-name ".gitignore" upstream))
          (init-project-test--git upstream "init" "-q")
          (init-project-test--git upstream "add" ".")
          (init-project-test--git upstream "commit" "-qm" "upstream")
          (write root "a.cc")
          (write-region "*.o\n" nil (expand-file-name ".gitignore" root))
          (init-project-test--git root "init" "-q")
          (init-project-test--git root "submodule" "add" "-q" upstream "lib/s")
          (init-project-test--git root "add" ".")
          (init-project-test--git root "commit" "-qm" "root")
          (write root "untracked.cc")
          (write root "lib/s/new.cc")
          (write root "a.o")
          (write root "lib/s/c.tmp")
          (let ((files (projectile-project-files root)))
            (should (equal (sort (copy-sequence files) #'string<)
                           '(".gitignore" ".gitmodules" "a.cc" "lib/s/.gitignore"
                             "lib/s/b.cc" "lib/s/new.cc" "untracked.cc")))))
      (delete-directory top t))))

(ert-deftest init-project-fd-check ()
  "D-183: startup stops when fd is not on `exec-path'."
  (init-test--load)
  (should (equal (emacs-cpp-project-fd-check) "fd"))
  (let ((exec-path nil))
    (should-error (emacs-cpp-project-fd-check))))

(ert-deftest init-project-auto-revert ()
  "D-162 (a): outside project roots unedited buffers follow their files through
auto-revert, notified or polled by platform; a buffer with unsaved edits keeps
them; buffers the reverter covers are left to it.  Batch Emacs delivers no
notifications, so the buffers are polled here, as on the Mac."
  (init-test--load)
  (should global-auto-revert-mode)
  (should (eq auto-revert-use-notify emacs-cpp-default-auto-revert-use-notify))
  (should (eq auto-revert-avoid-polling emacs-cpp-default-auto-revert-use-notify))
  (should (eq (default-value 'global-auto-revert-ignore-buffer)
              #'emacs-cpp-reverter-covers-p))
  (let* ((dir (make-temp-file "emacs-cpp-revert" t))
         (clean-file (expand-file-name "clean.h" dir))
         (edited-file (expand-file-name "edited.h" dir))
         (auto-revert-use-notify nil)
         clean edited)
    (unwind-protect
        (progn
          (write-region "enum class A {};\n" nil clean-file)
          (write-region "enum class B {};\n" nil edited-file)
          (setq clean (find-file-noselect clean-file)
                edited (find-file-noselect edited-file))
          ;; No version control, no .projectile: outside any root (D-163 (a)).
          (should-not (emacs-cpp-reverter-covers-p clean))
          (with-current-buffer edited (goto-char (point-max)) (insert "// mine\n"))
          (write-region "// checkout\nenum class A {};\n" nil clean-file)
          (write-region "// checkout\nenum class B {};\n" nil edited-file)
          (let ((later (time-add nil 10)))
            (set-file-times clean-file later)
            (set-file-times edited-file later))
          (auto-revert-buffers)
          (should (equal (with-current-buffer clean (buffer-string))
                         "// checkout\nenum class A {};\n"))
          (should (equal (with-current-buffer edited (buffer-string))
                         "enum class B {};\n// mine\n")))
      (dolist (buffer (list clean edited))
        (when (buffer-live-p buffer)
          (with-current-buffer buffer (set-buffer-modified-p nil))
          (kill-buffer buffer)))
      (delete-directory dir t))))

(provide 'init-project-test)
;;; init-project-test.el ends here
