;;; s25-probe.el --- S25: per-key latency recorder  -*- lexical-binding: t; -*-

;;; Commentary:

;; Spike code (T-166), never promoted.  Loaded with `-l' into an Emacs running the
;; shipped configuration (after init.el and `after-init-hook').  It visits S25_FILE,
;; puts point at the end of line S25_LINE and records, for every command run in that
;; buffer after a first SIGUSR1: when `pre-command-hook' started, when the command's body
;; ended, when `post-command-hook' ended and when the redisplay after it returned.
;; Timers and jsonrpc filter calls longer than 2 ms are recorded too, to name what a
;; key waited for.  A second SIGUSR1 writes S25_OUT (JSON) and exits.
;;
;; Modes (S25_MODE): `tty-*' gets its keys from the pty the driver writes to;
;; `gui-*' plays S25_SCHEDULE itself from timers (a key's arrival is then its
;; scheduled time, so time Emacs spent busy counts as waiting).  `*-off' opens the
;; file without eglot.

;;; Code:

(require 'cl-lib)

;; Nothing is written beside the file typed into.
(setq create-lockfiles nil
      auto-save-default nil
      make-backup-files nil
      confirm-kill-processes nil
      ;; Shown after `window-setup-hook' otherwise, over the file.
      inhibit-startup-screen t)

(defconst s25-mode (or (getenv "S25_MODE") (error "s25: S25_MODE unset")))
(defconst s25-file (or (getenv "S25_FILE") (error "s25: S25_FILE unset")))
(defconst s25-line (string-to-number (or (getenv "S25_LINE") (error "s25: S25_LINE unset"))))
(defconst s25-out (or (getenv "S25_OUT") (error "s25: S25_OUT unset")))
(defconst s25-ready (or (getenv "S25_READY") (error "s25: S25_READY unset")))
(defconst s25-schedule (getenv "S25_SCHEDULE"))
(defconst s25-eglot (not (string-suffix-p "-off" s25-mode)))
(defconst s25-gui (string-prefix-p "gui-" s25-mode))

(defvar s25--recording nil)
(defvar s25--rows nil)
(defvar s25--events nil)
(defvar s25--arrivals nil)
(defvar s25--pre nil)
(defvar s25--command-end nil)
(defvar s25--buffer nil)
(defvar s25--focus nil)

(defvar s25--gc-pre 0)

(defun s25--pre ()
  (setq s25--pre (float-time)
        s25--gc-pre gc-elapsed
        s25--command-end nil))

(defun s25--command-end ()
  (setq s25--command-end (float-time)))

(defun s25--post ()
  (when (and s25--recording s25--pre)
    (let* ((post (float-time))
           (drawn (redisplay))
           (done (float-time)))
      (push (vector s25--pre (or s25--command-end post) post done (if drawn 1 0)
                    gcs-done gc-elapsed (format "%s" this-command)
                    (key-description (this-command-keys-vector)) s25--gc-pre)
            s25--rows)))
  (setq s25--pre nil))

(defun s25--name (function)
  "FUNCTION's name; for a compiled closure the symbols among its constants."
  (cond
   ((symbolp function) (symbol-name function))
   ((and (compiled-function-p function) (not (subrp function))
         (vectorp (aref function 2)))
    (let ((text (format "closure: %s"
                        (seq-filter (lambda (constant)
                                      (and constant (symbolp constant)
                                           (not (keywordp constant))))
                                    (aref function 2)))))
      (substring text 0 (min 200 (length text)))))
   (t (let ((text (format "%S" function)))
        (substring text 0 (min 200 (length text)))))))

(defun s25--timed (kind function call)
  "Run CALL; record it under KIND with FUNCTION's name when it took over 2 ms."
  (if (not s25--recording)
      (funcall call)
    (let ((start (float-time)))
      (unwind-protect
          (funcall call)
        (let ((seconds (- (float-time) start)))
          (when (> seconds 0.002)
            (push (vector kind start seconds (s25--name function)) s25--events)))))))

(defun s25--around-timer (handler timer)
  (s25--timed "timer" (timer--function timer) (lambda () (funcall handler timer))))

(defun s25--around-filter (filter &rest arguments)
  (s25--timed "filter" 'jsonrpc--process-filter (lambda () (apply filter arguments))))

(defvar s25--methods (make-hash-table :test #'equal)
  "Request id to method, to name the reply a slow receive handled.")

(defun s25--before-send (_connection &rest arguments)
  (when-let* ((id (plist-get arguments :id))
              (method (plist-get arguments :method)))
    (puthash id (format "%s" method) s25--methods)))

(defun s25--around-receive (receive connection message)
  (s25--timed "receive"
              (intern (format "%s" (or (plist-get message :method)
                                       (format "reply to %s"
                                               (gethash (plist-get message :id)
                                                        s25--methods)))))
              (lambda () (funcall receive connection message))))

(defun s25--loaded (file)
  (when s25--recording
    (push (vector "load" (float-time) 0 (file-name-nondirectory file)) s25--events)))
(add-hook 'after-load-functions #'s25--loaded)

(advice-add 'timer-event-handler :around #'s25--around-timer)
(with-eval-after-load 'jsonrpc
  (advice-add 'jsonrpc--process-filter :around #'s25--around-filter)
  (advice-add 'jsonrpc-connection-receive :around #'s25--around-receive)
  (advice-add 'jsonrpc-connection-send :before #'s25--before-send))

(defun s25--hook-names (hook)
  "Names of HOOK's functions in the measured buffer, local ones first."
  (with-current-buffer s25--buffer
    (let ((local (and (local-variable-p hook) (symbol-value hook)))
          (global (default-value hook)))
      (vconcat (mapcar #'s25--name
                       (append (remq t local) (and (or (memq t local) (not local))
                                                   global)))))))

(defun s25--state ()
  "What runs per key in the measured buffer: hooks, minor modes, timers."
  (with-current-buffer s25--buffer
    (list :major (symbol-name major-mode)
          :minor (vconcat (mapcar #'symbol-name
                                  (seq-filter (lambda (mode)
                                                (and (boundp mode) (symbol-value mode)))
                                              minor-mode-list)))
          :pre-command-hook (s25--hook-names 'pre-command-hook)
          :post-command-hook (s25--hook-names 'post-command-hook)
          :before-change-functions (s25--hook-names 'before-change-functions)
          :after-change-functions (s25--hook-names 'after-change-functions)
          :post-self-insert-hook (s25--hook-names 'post-self-insert-hook)
          :window-scroll-functions (s25--hook-names 'window-scroll-functions)
          :idle-timers (vconcat (mapcar (lambda (timer)
                                          (format "%s %s" (timer--idle-delay timer)
                                                  (s25--name (timer--function timer))))
                                        timer-idle-list))
          :server (if (and s25-eglot (eglot-current-server))
                      (string-join (process-command
                                    (jsonrpc--process (eglot-current-server)))
                                   " ")
                    "")
          :emacs (emacs-version)
          :gc (format "gc-cons-threshold %s, gc-cons-percentage %s, after a full collection: %S"
                      gc-cons-threshold gc-cons-percentage (garbage-collect))
          :window (format "%dx%d, %d window(s), showing %s" (window-total-width)
                          (window-total-height) (count-windows)
                          (buffer-name (window-buffer)))
          :graphic (if (display-graphic-p) 1 0)
          :focus (vconcat (mapcar (lambda (state) (format "%s" state))
                                  (reverse s25--focus))))))

(defun s25--write-profile ()
  "Write the CPU profile's samples per function to S25_PROFILE: with the function
anywhere in the backtrace (total) and as the innermost frame (self)."
  (require 'profiler)
  (let ((log (profiler-cpu-log))
        (total (make-hash-table :test #'equal))
        (self (make-hash-table :test #'equal))
        (samples 0))
    (profiler-stop)
    (maphash (lambda (backtrace count)
               (setq samples (+ samples count))
               (let ((seen nil) (innermost t))
                 (seq-doseq (frame backtrace)
                   (when frame
                     (let ((name (s25--name frame)))
                       (when innermost
                         (setq innermost nil)
                         (puthash name (+ count (gethash name self 0)) self))
                       (unless (member name seen)
                         (push name seen)
                         (puthash name (+ count (gethash name total 0)) total)))))))
             log)
    (with-temp-file (getenv "S25_PROFILE")
      (insert (format "samples %d\n" samples))
      (dolist (table (list (cons "total" total) (cons "self" self)))
        (let (rows)
          (maphash (lambda (name count) (push (cons count name) rows)) (cdr table))
          (dolist (row (seq-take (sort rows :key #'car :reverse t) 45))
            (insert (format "%s %5.1f%% %s\n" (car table)
                            (/ (* 100.0 (car row)) (max 1 samples)) (cdr row)))))))))

(defun s25-finish ()
  "Write the records and exit."
  (interactive)
  (when (getenv "S25_PROFILE")
    (s25--write-profile))
  (push (frame-focus-state) s25--focus)
  (setq s25--recording nil)
  (let ((coding-system-for-write 'utf-8))
    (with-temp-file s25-out
      (insert (json-serialize
               (list :mode s25-mode
                     :rows (vconcat (reverse s25--rows))
                     :events (vconcat (reverse s25--events))
                     :arrivals (vconcat (reverse s25--arrivals))
                     :state (s25--state))))))
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when buffer-file-name
        (set-buffer-modified-p nil))))
  (kill-emacs 0))

(defun s25--play (items start)
  "Put the keys of ITEMS, (SECONDS . KEY) from START, into the command loop."
  (if (null items)
      (run-at-time 3 nil #'s25-finish)
    (let ((due (+ start (caar items)))
          (key (cdar items)))
      (run-at-time (max 0 (- due (float-time))) nil
                   (lambda ()
                     (push (vector due (float-time)) s25--arrivals)
                     (setq unread-command-events
                           (append unread-command-events
                                   (listify-key-sequence (kbd key))))
                     (s25--play (cdr items) start))))))

(defun s25--read-schedule ()
  (with-temp-buffer
    (insert-file-contents s25-schedule)
    (let (items)
      (while (not (eobp))
        (let ((fields (split-string (buffer-substring (point) (line-end-position)) " ")))
          (push (cons (string-to-number (nth 0 fields)) (nth 1 fields)) items))
        (forward-line 1))
      (nreverse items))))

(defun s25-start ()
  "Start recording; in a `gui-*' mode also start playing the schedule."
  (interactive)
  (push (frame-focus-state) s25--focus)
  (when (getenv "S25_EVAL")
    ;; A variant: one form evaluated in the measured buffer before the keys.
    (with-current-buffer s25--buffer
      (eval (read (getenv "S25_EVAL")) t)))
  (setq s25--recording t)
  (when (getenv "S25_PROFILE")
    (require 'profiler)
    (profiler-start 'cpu))
  (when s25-gui
    (s25--play (s25--read-schedule) (+ (float-time) 0.5))))

(defun s25-signal ()
  "The first SIGUSR1 starts recording, the second writes the records and exits.
\(SIGUSR2 enters the debugger, `debug-on-event'.)"
  (interactive)
  (if s25--recording (s25-finish) (s25-start)))

(define-key special-event-map [sigusr1] #'s25-signal)

(defun s25--compiling-p ()
  (and (featurep 'comp-run)
       (or (bound-and-true-p comp-files-queue)
           (> (comp--async-runnings) 0))))

(defun s25--poll-ready (timer-cell)
  "Write S25_READY once native compilation is over and, with eglot, a server is up."
  (when (and (not (s25--compiling-p))
             (with-current-buffer s25--buffer
               (or (not s25-eglot)
                   (and (eglot-managed-p) (eglot-current-server)))))
    (cancel-timer (car timer-cell))
    (with-temp-file s25-ready
      (insert (number-to-string (emacs-pid)) "\n"))))

(defun s25--open ()
  "Visit the file and attach the recorder; the last step of startup."
  (unless s25-eglot
    (remove-hook 'c++-ts-mode-hook #'emacs-cpp-presets-eglot-ensure))
  (find-file s25-file)
  (setq s25--buffer (current-buffer))
  (goto-char (point-min))
  (forward-line (1- s25-line))
  (end-of-line)
  (add-hook 'pre-command-hook #'s25--pre -100 t)
  (add-hook 'post-command-hook #'s25--command-end -100 t)
  (add-hook 'post-command-hook #'s25--post 100 t)
  ;; `eglot-ensure' starts the server after the next command; a graphical Emacs
  ;; nobody types into runs none.
  (keymap-global-set "<f19>" #'ignore)
  (setq unread-command-events (list 'f19))
  (let ((cell (list nil)))
    (setcar cell (run-at-time 0.5 0.25 #'s25--poll-ready cell))))

;; After startup: a file visited from `-l' is not shown.  The frame's size comes
;; from the command line: with `set-frame-size' here, eglot's load right after it
;; crashed Emacs 31.1 on the Mac twice (SIGSEGV in font_find_for_lface under
;; `char-displayable-p'; cause not established, RESULTS.md).
(defun s25--open-soon ()
  (run-at-time 0.5 nil #'s25--open))
(add-hook 'window-setup-hook #'s25--open-soon 100)

;;; s25-probe.el ends here
