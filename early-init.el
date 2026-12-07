;;; early-init.el --- emacs-cpp: settings needed before the first frame  -*- lexical-binding: t; -*-

;;; Commentary:

;; Loaded through the symlink ~/.emacs.d/early-init.el (D-003).  Only settings that
;; must exist before packages or the first frame belong here (DESIGN 5).

;;; Code:

;; Startup allocates far more than the default 800 KB between collections: 22 of them
;; took 0.22 of 0.36 s (T-008, DESIGN 11).  64 MB leaves one (startup 0.15 s).
(setq gc-cons-threshold (* 64 1024 1024))

(defconst emacs-cpp-gc-cons-threshold (* 32 1024 1024)
  "`gc-cons-threshold' once startup is over (D-221, superseding D-038's default).
A collection takes 23 - 45 ms on the Mac whatever was allocated; at Emacs's
default one followed every thirtieth key typed, three times as often in a
buffer eglot manages (S25: 107 a run, the slowest 1 % of keys at 45 - 58 ms).
At 32 MB: 5 a run, 23 ms.")

(defun emacs-cpp-gc-after-startup ()
  "Set `gc-cons-threshold' to `emacs-cpp-gc-cons-threshold'."
  (setq gc-cons-threshold emacs-cpp-gc-cons-threshold))
(add-hook 'emacs-startup-hook #'emacs-cpp-gc-after-startup 100)

;; An init file Emacs loads in place of ~/.emacs.d/init.el makes it skip this
;; configuration without a word; early-init.el still runs then (D-260, tried
;; 2026-12-07).  Emacs loads "~/.emacs" with `load', which takes .elc, then .el,
;; then the bare name, and "init" in ~/.emacs.d the same way, so a stale init.elc
;; wins over the link to this repository's init.el (`_emacs' is read only on
;; MS-DOS and Windows, startup.el).
(defun emacs-cpp-shadowing-init-files (&optional home emacs-dir)
  "Return the existing files Emacs would load instead of this configuration.
HOME defaults to \"~\", EMACS-DIR to `user-emacs-directory' (D-260)."
  (let ((home (or home "~")))
    (seq-filter #'file-exists-p
                (list (expand-file-name ".emacs.elc" home)
                      (expand-file-name ".emacs.el" home)
                      (expand-file-name ".emacs" home)
                      (expand-file-name "init.elc" (or emacs-dir user-emacs-directory))))))

(dolist (file (emacs-cpp-shadowing-init-files))
  (delay-warning
   'emacs-cpp
   (format-message "Emacs loads %s instead of ~/.emacs.d/init.el, so this \
configuration does not run.  Move it aside and restart Emacs: mv %s %s.retired (D-260)"
                   (abbreviate-file-name file) (abbreviate-file-name file)
                   (abbreviate-file-name file))
   :warning))

;; Packages come from the submodules in lib/ (D-006), never from package.el.
(setq package-enable-at-startup nil)

;; No tool bar yet: the first frame is drawn without it.  startup.el still builds
;; Emacs's stock buttons (`tool-bar-setup', every interactive session);
;; lisp/init-toolbar.el puts its own map in their place and shows the bar once
;; startup is over (D-210, D-211).
(push '(tool-bar-lines . 0) default-frame-alist)
(setq tool-bar-mode nil)

;;; early-init.el ends here
