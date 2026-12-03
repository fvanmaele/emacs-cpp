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

;; Packages come from the submodules in lib/ (D-006), never from package.el.
(setq package-enable-at-startup nil)

;; No tool bar yet: the first frame is drawn without it.  startup.el still builds
;; Emacs's stock buttons (`tool-bar-setup', every interactive session);
;; lisp/init-toolbar.el puts its own map in their place and shows the bar once
;; startup is over (D-210, D-211).
(push '(tool-bar-lines . 0) default-frame-alist)
(setq tool-bar-mode nil)

;;; early-init.el ends here
