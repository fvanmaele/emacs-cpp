;;; nav.el --- S26 (T-176): M-. and M-? on virtual methods  -*- lexical-binding: t; -*-
;; Spike code, never promoted.  Run by run.sh: emacs -Q --batch with the shipped config.
;; Environment: S26_ROOT (the project copy), S26_OUT (log, appended), S26_KIND (patched
;; or stock), S26_CLANGD (program), S26_STATE (the preset state file), S26_MODE
;; ("index", or "SITE QUERY RUN": one fresh clangd, the first and a repeated QUERY).
;; jsonrpc's request timeout (10 s as shipped) is raised to 300 s so a long wait is
;; measured, not cut; a time over 10 s is one the shipped config reports as a timeout.
;; T-202 (after the run): S26_KIND `noflags' runs S26_CLANGD without the patched flags;
;; S26_CLANGD_LOG, when set, receives clangd's log; each result line gives clangd's CPU
;; time (`ps') right after the first answer; S26_EXTRA_ARGS adds clangd arguments.
;; T-205: S26_KIND `unpatched' runs S26_CLANGD, built without the patches, as stock.
(require 'init-test)
(init-test--load)
(require 'eglot)
(require 'xref)

(defvar s26-root (file-name-as-directory (getenv "S26_ROOT")))
(defvar s26-out (getenv "S26_OUT"))
(defvar s26-kind (getenv "S26_KIND"))
(defvar s26-clangd (getenv "S26_CLANGD"))
(defvar s26-mode (split-string (getenv "S26_MODE")))

(setq jsonrpc-default-request-timeout 300)
(setq emacs-cpp-presets-state-file (getenv "S26_STATE"))
(pcase s26-kind
  ("patched" (setq emacs-cpp-clangd-program s26-clangd))
  ((or "stock" "noflags" "unpatched") (setq emacs-cpp-clangd-program nil)
   (advice-add 'emacs-cpp-presets--clangd-program :override
               (lambda () (list s26-clangd))))
  (_ (error "s26: S26_KIND is %S, not patched, stock, noflags or unpatched" s26-kind)))
;; The patched clangd says which path answered at the verbose level.
(advice-add 'emacs-cpp-presets--clangd-command :filter-return
            (lambda (command)
              (append command '("--log=verbose")
                      (split-string (or (getenv "S26_EXTRA_ARGS") "")))))

;; Site: (NAME FILE REGEXP); point goes to the start of REGEXP's group 1.
(defconst s26-sites
  '(("V1" "src/s26_sites.cc" "m\\.\\(inner\\)(")
    ("V2" "include/rmo/ropt/metric.h" "virtual double \\(inner\\)(")
    ("V3" "include/rmo/ropt/metric.h" "double \\(inner\\)(.*) const override")
    ("C1" "src/s26_sites.cc" "m\\.\\(norm\\)(")
    ("C2" "src/s26_sites.cc" "+ \\(free_control\\)(")))

(defun s26-say (fmt &rest args)
  (let ((line (apply #'format fmt args)))
    (princ (concat line "\n"))
    (write-region (concat line "\n") nil s26-out t 'silent)))

(defun s26-ms (t0) (round (* 1000 (float-time (time-subtract nil t0)))))

(defun s26-wait (pred seconds)
  "Wait until PRED is non-nil or SECONDS pass; return PRED's value."
  (let ((end (+ (float-time) seconds)) value)
    (while (and (not (setq value (funcall pred))) (< (float-time) end))
      (accept-process-output nil 0.05))
    value))

(defun s26-open (file)
  "Visit FILE of the copy and return its buffer once eglot manages it."
  (let ((buffer (find-file-noselect (expand-file-name file s26-root))))
    (with-current-buffer buffer
      (run-hooks 'post-command-hook)    ; `eglot-ensure' connects from it
      (unless (s26-wait #'eglot-current-server 120)
        (error "s26: no eglot server for %s" file)))
    buffer))

(defun s26-stderr-end (server)
  (with-current-buffer (jsonrpc-stderr-buffer server) (point-max)))

(defun s26-path (server from)
  "Which path the patched clangd says answered, from its log after FROM."
  (if (member s26-kind '("stock" "noflags" "unpatched"))
      s26-kind
    (with-current-buffer (jsonrpc-stderr-buffer server)
      (let ((text (buffer-substring-no-properties from (point-max))))
        (cond ((string-match-p "answered from the index shard" text) "index")
              ((string-match-p "needs? the AST" text) "ast")
              (t "?"))))))

(defun s26-locations (xrefs)
  (sort (delete-dups
         (mapcar (lambda (xref)
                   (let ((location (xref-item-location xref)))
                     (format "%s:%s:%s"
                             (file-relative-name (xref-location-group location) s26-root)
                             (xref-location-line location)
                             (or (ignore-errors (xref-file-location-column location)) "?"))))
                 xrefs))
        #'string<))

(defun s26-ask (query)
  "Ask QUERY at point; return (MS PATH LOCATIONS) or (MS PATH ERROR-STRING)."
  (let* ((server (eglot-current-server))
         (from (s26-stderr-end server))
         (identifier (xref-backend-identifier-at-point 'eglot))
         (t0 (current-time))
         (answer (condition-case err
                     (s26-locations (if (equal query "def")
                                        (xref-backend-definitions 'eglot identifier)
                                      (xref-backend-references 'eglot identifier)))
                   (error (error-message-string err))))
         (ms (s26-ms t0)))
    ;; Let the log catch up with the reply before reading it.
    (accept-process-output nil 0.2)
    (list ms (s26-path server from) answer)))

(defun s26-cpu (server)
  "clangd's CPU time so far, as `ps' prints it."
  (string-trim (shell-command-to-string
                (format "ps -o time= -p %d"
                        (process-id (jsonrpc--process server))))))

(defun s26-show (answer)
  (if (stringp answer) (format "ERROR %s" answer) (format "%d loc" (length answer))))

(defun s26-session (site query run)
  (pcase-let* ((`(,_ ,file ,regexp) (or (assoc site s26-sites) (error "s26: no site %s" site)))
               (t0 (current-time))
               (buffer (s26-open file))
               (connected (s26-ms t0)))
    (with-current-buffer buffer
      (goto-char (point-min))
      (unless (re-search-forward regexp nil t) (error "s26: %s not found in %s" regexp file))
      (goto-char (match-beginning 1))
      (pcase-let* ((`(,ms1 ,path1 ,answer1) (s26-ask query))
                   (cpu (s26-cpu (eglot-current-server)))
                   (`(,ms2 ,path2 ,answer2) (s26-ask query)))
        (s26-say "%s r%s %s %s: first %d ms [%s] %s; repeat %d ms [%s] %s; connect %d ms; line %d; cpu %s"
                 s26-kind run site query ms1 path1 (s26-show answer1)
                 ms2 path2 (s26-show answer2) connected (line-number-at-pos) cpu)
        (unless (stringp answer1)
          (s26-say "  locs %s r%s %s %s: %s" s26-kind run site query
                   (string-join answer1 " "))))
      (when-let* ((file (getenv "S26_CLANGD_LOG")))
        (with-current-buffer (jsonrpc-stderr-buffer (eglot-current-server))
          (write-region nil nil file nil 'silent)))
      (eglot-shutdown (eglot-current-server)))))

(defun s26-index ()
  "Index the copy: wait until clangd's progress reporters stay empty for 30 s."
  (let* ((t0 (current-time))
         (buffer (s26-open "src/s26_sites.cc"))
         (server (with-current-buffer buffer (eglot-current-server)))
         (seen nil) (quiet nil))
    (while (let ((busy (> (hash-table-count (eglot--progress-reporters server)) 0)))
             (when busy (setq seen t quiet nil))
             (when (and seen (not busy) (not quiet)) (setq quiet (current-time)))
             (not (or (and quiet (> (float-time (time-subtract nil quiet)) 30))
                      (> (float-time (time-subtract nil t0)) 3600))))
      (accept-process-output nil 0.5))
    (s26-say "%s index: %s after %d s" s26-kind
             (if quiet "progress ended" "NOT ENDED (3600 s cap)") (/ (s26-ms t0) 1000))
    (with-current-buffer buffer (eglot-shutdown server))
    (unless quiet (error "s26: indexing did not end"))))

(pcase s26-mode
  (`("index") (s26-index))
  (`(,site ,query ,run) (s26-session site query run))
  (_ (error "s26: S26_MODE is %S" (getenv "S26_MODE"))))
