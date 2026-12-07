;;; t230.el --- T-230: does a breakpoint resolve when the paths differ by a link?  -*- lexical-binding: t; -*-

;;; Commentary:

;; Run by t230.sh, one case per Emacs.  Env: T230_CONFIGURE (the project root as
;; configured), T230_OPEN (as opened in Emacs), T230_MODE (plain | prefix |
;; source-map | substitute-path), T230_ADAPTER (lldb-preset | gdb-preset),
;; T230_WORK (the case's directory).  Writes the stub project of init-debug-test,
;; configures and builds it as `C-c p c o' / `c c' do, sets a breakpoint in the
;; buffer and starts the session; prints `t230:' lines and one `t230-result:' line.
;; A measurement for an owner's question (O-134), never app code.

;;; Code:
(require 'init-test)
(require 'init-debug-test)
(init-test--load)
(require 'dape)

(defun t230--line (format-string &rest args)
  (princ (concat "t230: " (apply #'format format-string args) "\n")))

(let* ((configure-root (file-name-as-directory (getenv "T230_CONFIGURE")))
       (open-root (file-name-as-directory (getenv "T230_OPEN")))
       (mode (getenv "T230_MODE"))
       (adapter (intern (getenv "T230_ADAPTER")))
       (emacs-cpp-presets-state-file (expand-file-name "state.eld" (getenv "T230_WORK")))
       (dir (expand-file-name "build/debug" open-root)))
  (let ((default-directory configure-root))
    (unless (eql 0 (call-process-shell-command (emacs-cpp-presets-configure-command)))
      (error "configure failed"))
    (unless (eql 0 (call-process "cmake" nil nil nil "--build" "build/debug"))
      (error "build failed")))
  (let* ((source-dir (file-name-as-directory (car (emacs-cpp-presets-targets dir))))
         (source (find-file-noselect (expand-file-name "src/main.cc" open-root)))
         (init-debug-test--stops 0)
         (dape-start-hook nil) (dape-update-ui-hook nil) (dape-display-source-hook nil)
         (dape-stopped-hook (list (lambda () (cl-incf init-debug-test--stops))))
         (compilation-ask-about-save nil)
         (emacs-cpp-debug--program-history nil)
         (seen-live nil)
         config)
    (t230--line "file API source %s" source-dir)
    (t230--line "buffer %s" (buffer-file-name source))
    (with-current-buffer source
      (goto-char (point-min))
      (search-forward "int result")
      (dape-breakpoint-toggle)
      (cl-letf (((symbol-function 'completing-read) (lambda (&rest _) "toy")))
        (setq config (let ((default-directory open-root))
                       (dape--config-eval adapter nil))))
      (pcase mode
        ("plain")
        ("prefix"
         (setq config (plist-put (plist-put config 'prefix-local open-root)
                                 'prefix-remote source-dir)))
        ("source-map"
         (setq config (plist-put config :initCommands
                                 (vconcat (plist-get config :initCommands)
                                          (vector (format "settings set target.source-map %s %s"
                                                          (directory-file-name source-dir)
                                                          (directory-file-name open-root)))))))
        ("substitute-path"
         (let ((script (expand-file-name "substitute.gdb" (getenv "T230_WORK"))))
           (write-region (format "set substitute-path %s %s\n"
                                 (directory-file-name source-dir)
                                 (directory-file-name open-root))
                         nil script)
           (setq emacs-cpp-debug-gdb-scripts (list script))
           (setq config (let ((default-directory open-root))
                          (cl-letf (((symbol-function 'completing-read)
                                     (lambda (&rest _) "toy")))
                            (dape--config-eval adapter nil))))))
        (_ (error "unknown mode %s" mode)))
      (dape config))
    (let ((stopped (init-debug-test--wait
                    (lambda ()
                      (when (dape--live-connections) (setq seen-live t))
                      (or (and (> init-debug-test--stops 0) (init-debug-test--connection))
                          (and seen-live (null (dape--live-connections)))))
                    120))
          (breakpoint (car dape--breakpoints)))
      (t230--line "verified %S" (cl-loop for (_connection value)
                                          on (dape--breakpoint-verified breakpoint)
                                          by #'cddr collect value))
      (if (not (and (> init-debug-test--stops 0) (init-debug-test--connection)))
          (progn
            (t230--line "stopped no (%s)" (if stopped "the session ended" "timeout"))
            (princ (format "t230-result: stopped no, verified %S\n"
                           (cl-loop for (_connection value)
                                    on (dape--breakpoint-verified breakpoint)
                                    by #'cddr collect value))))
        (let* ((connection (init-debug-test--connection))
               (frame (init-debug-test--top-frame))
               (path (plist-get (plist-get frame :source) :path))
               (local (dape--file-name-local connection path)))
          (t230--line "stopped yes: %s line %s, frame path %s" (plist-get frame :name)
                      (plist-get frame :line) path)
          (t230--line "frame shown in %s (the breakpoint's buffer: %s)" local
                      (if (eq (find-buffer-visiting local) source) "yes" "no"))
          (princ (format "t230-result: stopped yes, shown in the breakpoint's buffer %s\n"
                         (if (eq (find-buffer-visiting local) source) "yes" "no"))))
        (dape-kill (dape--live-connection 'last t))
        (init-debug-test--wait (lambda () (null (dape--live-connections))) 30)))))
(kill-emacs 0)
;;; t230.el ends here
