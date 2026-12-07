;;; doctor.el --- emacs-cpp: every check of the machine at once  -*- lexical-binding: t; -*-

;;; Commentary:

;; Run by `make doctor' (D-260, DESIGN 5.1) in `emacs -Q --batch': every check of
;; lisp/emacs-cpp-checks.el, made as the configuration would make it, one line
;; each (ok, FAIL or warn, each miss with its fix), then the counts; exit 1 on any
;; FAIL.  It reads and changes nothing: `custom-file' is read for the owner's saved
;; values, not loaded.  It runs before `make packages' too; a check that needs a
;; package is skipped then, as one that needs the platform's defaults is on a
;; platform without them.

;;; Code:

(defconst emacs-cpp-root
  (file-name-directory
   (directory-file-name (file-name-directory (or load-file-name buffer-file-name))))
  "Root of the emacs-cpp repository (the parent of scripts/).")

(require 'cl-lib)
(require 'emacs-cpp-checks (expand-file-name "lisp/emacs-cpp-checks" emacs-cpp-root))

(defvar emacs-cpp-default-exec-path-prepend)

(defun emacs-cpp-doctor--defaults ()
  "Load the platform's defaults file and put its directories on `exec-path'.
Return non-nil when the platform has one (init.el does the same, D-055, D-089)."
  (when-let* ((feature (alist-get system-type emacs-cpp-checks-platform-defaults)))
    (require feature (expand-file-name (concat "lisp/" (symbol-name feature))
                                       emacs-cpp-root))
    (emacs-cpp-checks-prepend-exec-path emacs-cpp-default-exec-path-prepend)
    t))

(defun emacs-cpp-doctor--packages ()
  "Load lib/load-path.el when `make packages' has written it; return non-nil then."
  (let ((file (expand-file-name "lib/load-path.el" emacs-cpp-root)))
    (when (file-exists-p file)
      (load file nil t)
      t)))

(defun emacs-cpp-doctor--line (status label &optional message)
  "Print STATUS and LABEL, then MESSAGE with its later lines indented."
  (princ (if message
             (format "%s %s: %s\n" status label
                     (replace-regexp-in-string "\n" "\n    " message))
           (format "%s %s\n" status label))))

(defun emacs-cpp-doctor-run (&optional checks)
  "Run CHECKS, by default `emacs-cpp-checks', printing a line each.
Return the number of failures (a warning is not one)."
  (let ((defaults (emacs-cpp-doctor--defaults))
        (packages (emacs-cpp-doctor--packages))
        (counts (list :ok 0 :FAIL 0 :warn 0 :skipped 0)))
    (dolist (entry (or checks emacs-cpp-checks))
      (let* ((name (car entry))
             (plist (cdr entry))
             (platform (plist-get plist :platform))
             (needs (plist-get plist :needs)))
        (cond
         ((and platform (not (eq platform system-type))))
         ((and (plist-get plist :needs-defaults) (not defaults))
          (emacs-cpp-doctor--line "skipped" name "needs the platform's defaults file")
          (cl-incf (plist-get counts :skipped)))
         ((and needs (not packages))
          (emacs-cpp-doctor--line "skipped" name "needs `make packages'")
          (cl-incf (plist-get counts :skipped)))
         (t
          (when needs
            (require needs))
          (dolist (item (or (plist-get plist :each) '(nil)))
            (let* ((label (if item (format "%s %s" name item) (symbol-name name)))
                   (message
                    (condition-case err
                        (apply (emacs-cpp-checks--function name)
                               (if item
                                   (funcall (plist-get plist :args) item)
                                 (funcall (plist-get plist :args))))
                      (error (format "the check could not run: %s"
                                     (error-message-string err)))))
                   (status (cond ((null message) "ok")
                                 ((eq (plist-get plist :severity) 'warning) "warn")
                                 (t "FAIL"))))
              (emacs-cpp-doctor--line status label message)
              (cl-incf (plist-get counts (intern (concat ":" status))))))))))
    (princ (format "\n%d ok, %d FAIL, %d warn, %d skipped\n"
                   (plist-get counts :ok) (plist-get counts :FAIL)
                   (plist-get counts :warn) (plist-get counts :skipped)))
    (plist-get counts :FAIL)))

(defun emacs-cpp-doctor-batch ()
  "Run every check; exit 1 when one failed, else 0 (`make doctor')."
  (setq custom-file (expand-file-name "custom.el" user-emacs-directory))
  (kill-emacs (if (> (emacs-cpp-doctor-run) 0) 1 0)))

(provide 'doctor)
;;; doctor.el ends here
