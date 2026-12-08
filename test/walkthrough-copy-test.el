;;; walkthrough-copy-test.el --- a walkthrough's copy  -*- lexical-binding: t; -*-

;;; Commentary:

;; scripts/walkthrough-copy.sh (T-252, DESIGN Walkthroughs) makes the copy a walk
;; runs on: its own HOME with the configuration's two links, the "shapes" project
;; with three git branches, and start.sh naming the copy and its server.  A group but
;; W-3 gets the debug preset configured (needs cmake and ninja).  The script refuses a
;; directory that holds files and one inside the repository, and creates nothing then.

;;; Code:

(require 'ert)
(require 'build-packages)

(defun walkthrough-copy-test--run (&rest args)
  "Run walkthrough-copy.sh with ARGS.  Return (EXIT . OUTPUT)."
  (with-temp-buffer
    (let ((exit (apply #'call-process (executable-find "sh") nil t nil
                       (expand-file-name "scripts/walkthrough-copy.sh" build-packages-root)
                       args)))
      (cons exit (buffer-string)))))

(defun walkthrough-copy-test--dir (output)
  "Return the directory the script's OUTPUT names."
  (and (string-match "^walkthrough-copy: W-[0-9]+ in \\(.+\\) ([0-9]+ KB)$" output)
       (match-string 1 output)))

(defmacro walkthrough-copy-test--in-parent (var &rest body)
  "Run BODY with VAR a fresh directory, removed afterwards."
  (declare (indent 1))
  `(let ((,var (file-name-as-directory (make-temp-file "walkthrough-copy-test" t))))
     (unwind-protect (progn ,@body)
       (delete-directory ,var t))))

(ert-deftest walkthrough-copy-writes-the-copy ()
  "W-3: links, the project, three branches, start.sh; not configured."
  (skip-unless (executable-find "git"))
  (walkthrough-copy-test--in-parent parent
    (let* ((result (walkthrough-copy-test--run "W-3" (expand-file-name "copy" parent)))
           (dir (walkthrough-copy-test--dir (cdr result))))
      (should (eql 0 (car result)))
      (should dir)
      (should (file-equal-p dir (expand-file-name "copy" parent)))
      (dolist (name '("init.el" "early-init.el"))
        (let ((link (expand-file-name (concat "home/.emacs.d/" name) dir)))
          (should (file-symlink-p link))
          (should (file-equal-p link (expand-file-name name build-packages-root)))))
      (let ((custom (expand-file-name "home/.emacs.d/custom.el" dir)))
        (should (eq (file-executable-p "/opt/clangd-index-nav/bin/clangd")
                    (file-exists-p custom)))
        ;; With a lexical-binding cookie: no `*Warnings*' at startup (T-259).
        (when (file-exists-p custom)
          (with-temp-buffer
            (insert-file-contents custom)
            (should (string-match-p "-\*- lexical-binding: t; -\*-"
                                    (buffer-substring (point-min) (line-end-position)))))))
      (dolist (file '("CMakeLists.txt" "CMakePresets.json" "include/shapes/rectangle.h"
                      "src/rect_impl.cc" "tests/test_perimeter.cc" "python/analysis.py"
                      "notes.md" ".dir-locals.el" ".clang-tidy"))
        (should (file-exists-p (expand-file-name (concat "project/" file) dir))))
      (should-not (file-exists-p (expand-file-name "project/build" dir)))
      (with-temp-buffer
        (should (eql 0 (call-process "git" nil t nil "-C" (expand-file-name "project" dir)
                                     "branch" "--format=%(refname:short)")))
        (should (equal (sort (split-string (buffer-string)) #'string<)
                       '("clash" "feature" "main"))))
      (with-temp-buffer
        (call-process "git" nil t nil "-C" (expand-file-name "project" dir) "status"
                      "--porcelain")
        (should (equal (buffer-string) "")))
      (let ((start (expand-file-name "start.sh" dir)))
        (should (file-executable-p start))
        (with-temp-buffer
          (insert-file-contents start)
          (should (search-forward (format "here='%s'" dir) nil t))
          (should (search-forward "\"walk-W-3\"" nil t)))))))

(ert-deftest walkthrough-copy-configures-the-debug-preset ()
  "W-1: the debug preset configured; the database names the copy as the script did."
  (skip-unless (and (executable-find "git") (executable-find "cmake")
                    (executable-find "ninja")))
  (walkthrough-copy-test--in-parent parent
    (let* ((result (walkthrough-copy-test--run "W-1" (expand-file-name "copy" parent)))
           (dir (walkthrough-copy-test--dir (cdr result)))
           (database (expand-file-name "project/build/debug/compile_commands.json" dir)))
      (should (eql 0 (car result)))
      (should (file-exists-p database))
      (with-temp-buffer
        (insert-file-contents database)
        (should (search-forward (concat "\"file\": \"" dir "/project/src/main.cc\"")
                                nil t))))))

(ert-deftest walkthrough-copy-refuses-a-directory-with-files ()
  "A directory that holds a file is refused and left as it was."
  (walkthrough-copy-test--in-parent parent
    (write-region "x" nil (expand-file-name "keep" parent) nil 'no-message)
    (let ((result (walkthrough-copy-test--run "W-2" parent)))
      (should-not (eql 0 (car result)))
      (should (string-search "is not empty" (cdr result)))
      (should (equal (directory-files parent nil "\\`[^.]") '("keep"))))))

(ert-deftest walkthrough-copy-defaults-to-home ()
  "D-273: without DIR the copy is ~/walk-W-n; a second run refuses it, unchanged."
  (skip-unless (executable-find "git"))
  (walkthrough-copy-test--in-parent parent
    (let* ((process-environment (cons (concat "HOME=" parent) process-environment))
           (result (walkthrough-copy-test--run "W-3"))
           (dir (walkthrough-copy-test--dir (cdr result))))
      (should (eql 0 (car result)))
      (should (file-equal-p dir (expand-file-name "walk-W-3" parent)))
      (should (file-exists-p (expand-file-name "project/CMakeLists.txt" dir)))
      (let ((again (walkthrough-copy-test--run "W-3")))
        (should-not (eql 0 (car again)))
        (should (string-search "is not empty" (cdr again)))
        (should (equal (directory-files dir nil "\\`[^.]")
                       '("home" "project" "start.sh")))))))

(ert-deftest walkthrough-copy-refuses-the-repository ()
  "A directory inside the repository is refused before it is created."
  (let ((dir (expand-file-name "walkthrough-copy-test-never" build-packages-root)))
    (should-not (file-exists-p dir))
    (let ((result (walkthrough-copy-test--run "W-1" dir)))
      (should-not (eql 0 (car result)))
      (should (string-search "inside the repository" (cdr result)))
      (should-not (file-exists-p dir)))))

(ert-deftest walkthrough-copy-refuses-a-bad-group ()
  "A group not spelled W-n is refused with the usage line."
  (let ((result (walkthrough-copy-test--run "W1")))
    (should (eql 2 (car result)))
    (should (string-search "usage:" (cdr result)))))

(provide 'walkthrough-copy-test)
;;; walkthrough-copy-test.el ends here
