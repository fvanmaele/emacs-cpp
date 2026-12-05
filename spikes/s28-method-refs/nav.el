;;; nav.el --- S28 (T-209): method references from the index with overrides  -*- lexical-binding: t; -*-
;; Spike code, never promoted.  Run by run.sh: emacs -Q --batch with the shipped config
;; and the prototype clangd as `emacs-cpp-clangd-program' (the patched flags on).
;; Environment: S28_ROOT (the indexed project copy), S28_OUT (log, appended),
;; S28_CLANGD (the prototype, or stock with S28_KIND=stock), S28_STATE (the preset state file), S28_LOGS (directory
;; for clangd's logs), S28_MODE ("SITE RUN"), S28_RESOURCE_DIR (optional: the resource
;; directory of the clangd that wrote the copy's shards; a stored command names it, and
;; patch 0017 declines a shard whose command differs from the current one).
;; Every session opens `src/s26_sites.cc' first.  V1, C1: `M-?' asked at once after eglot
;; connects, then repeated.  V2, V3: `metric.h' opened 20 s after the source (S26's
;; wait), then `M-?' at once and repeated.  U: a call to `inner' inserted into the open
;; source and not saved, then `M-?' on V1's `inner'.  jsonrpc's request timeout is 300 s
;; so a long wait is measured, not cut.
(require 'init-test)
(init-test--load)
(require 'eglot)
(require 'xref)

(defvar s28-root (file-name-as-directory (getenv "S28_ROOT")))
(defvar s28-out (getenv "S28_OUT"))
(defvar s28-logs (getenv "S28_LOGS"))
(defvar s28-mode (split-string (getenv "S28_MODE")))

(setq jsonrpc-default-request-timeout 300)
(setq emacs-cpp-presets-state-file (getenv "S28_STATE"))
(if (equal (getenv "S28_KIND") "stock")
    ;; S28_KIND=stock: S28_CLANGD is a stock clangd, run without the patched flags
    ;; (as S26 ran it), for the reference answers.
    (progn (setq emacs-cpp-clangd-program nil)
           (advice-add 'emacs-cpp-presets--clangd-program :override
                       (let ((program (getenv "S28_CLANGD"))) (lambda () (list program)))))
  (setq emacs-cpp-clangd-program (getenv "S28_CLANGD")))
(defvar s28-resource-dir (getenv "S28_RESOURCE_DIR"))
(advice-add 'emacs-cpp-presets--clangd-command :filter-return
            (lambda (command)
              (append command '("--log=verbose")
                      (and s28-resource-dir (> (length s28-resource-dir) 0)
                           (list (concat "--resource-dir=" s28-resource-dir))))))

;; Stock's distinct locations (S26, s26.log run 1, both clangds alike; RUN.md criterion 1).
(defconst s28-inner-refs
  '("include/rmo/ropt/fas.h:191:58" "include/rmo/ropt/fas.h:319:62"
    "include/rmo/ropt/fas.h:393:58" "include/rmo/ropt/metric.h:24:33"
    "include/rmo/ropt/metric.h:26:80" "include/rmo/ropt/metric.h:52:25"
    "include/rmo/ropt/metric.h:77:25" "include/rmo/ropt/solver.h:232:53"
    "src/s26_sites.cc:17:23" "staging/test/gradient.cc:194:36"
    "staging/test/positive_coarse.cc:261:56"))
;; V3 (`OperatorMetric::inner'): stock 23.1.6's answer with the header opened 20 s after
;; the source (S28 2026-12-05 17:05, S26's stock copy): its own references and those of
;; `MetricBase::inner' it overrides, not the sibling override in `EuclideanMetric'.
(defconst s28-override-refs
  '("include/rmo/ropt/fas.h:191:58" "include/rmo/ropt/fas.h:319:62"
    "include/rmo/ropt/fas.h:393:58" "include/rmo/ropt/metric.h:24:33"
    "include/rmo/ropt/metric.h:26:80" "include/rmo/ropt/metric.h:52:25"
    "include/rmo/ropt/solver.h:232:53" "src/s26_sites.cc:17:23"
    "staging/test/gradient.cc:194:36" "staging/test/lumping.cc:389:45"
    "staging/test/positive_coarse.cc:261:56"))
(defconst s28-norm-refs
  '("include/rmo/gpe/residual.h:114:24" "include/rmo/gpe/residual.h:152:24"
    "include/rmo/gpe/residual.h:199:24" "include/rmo/ropt/fas.h:464:32"
    "include/rmo/ropt/fas.h:464:53" "include/rmo/ropt/metric.h:26:25"
    "include/rmo/ropt/oracle_coarse.h:121:71" "src/s26_sites.cc:18:23"
    "staging/test/gradient.cc:189:30" "staging/test/gradient.cc:207:41"
    "staging/test/gradient.cc:207:75" "staging/test/lumping.cc:399:73"
    "staging/test/lumping.cc:400:92"))

;; (NAME FILE REGEXP EXPECTED); point goes to REGEXP's group 1.
(defconst s28-sites
  `(("V1" "src/s26_sites.cc" "m\\.\\(inner\\)(" ,s28-inner-refs)
    ("C1" "src/s26_sites.cc" "m\\.\\(norm\\)(" ,s28-norm-refs)
    ("V2" "include/rmo/ropt/metric.h" "virtual double \\(inner\\)(" ,s28-inner-refs)
    ("V3" "include/rmo/ropt/metric.h" "double \\(inner\\)(.*) const override"
     ,s28-override-refs)
    ("U" "src/s26_sites.cc" "m\\.\\(inner\\)(" nil)))

(defconst s28-unsaved-line "    (void)m.inner(u, u);  // S28: unsaved"
  "Inserted after V1's line in U; never saved.")

(defun s28-say (fmt &rest args)
  (let ((line (apply #'format fmt args)))
    (princ (concat line "\n"))
    (write-region (concat line "\n") nil s28-out t 'silent)))

(defun s28-ms (t0) (round (* 1000 (float-time (time-subtract nil t0)))))

(defun s28-wait (pred seconds)
  "Wait until PRED is non-nil or SECONDS pass; return PRED's value."
  (let ((end (+ (float-time) seconds)) value)
    (while (and (not (setq value (funcall pred))) (< (float-time) end))
      (accept-process-output nil 0.05))
    value))

(defun s28-open (file)
  "Visit FILE of the copy; return its buffer once eglot manages it."
  (let ((buffer (find-file-noselect (expand-file-name file s28-root))))
    (with-current-buffer buffer
      (run-hooks 'post-command-hook)    ; `eglot-ensure' connects from it
      (unless (s28-wait #'eglot-current-server 120)
        (error "s28: no eglot server for %s" file)))
    buffer))

(defun s28-goto (site)
  (let ((regexp (nth 2 (assoc site s28-sites))))
    (goto-char (point-min))
    (unless (re-search-forward regexp nil t) (error "s28: %s not found" regexp))
    (goto-char (match-beginning 1))))

(defun s28-log-end (server)
  (with-current-buffer (jsonrpc-stderr-buffer server) (point-max)))

(defun s28-path (server from)
  "Which path the patched clangd's log names after FROM."
  (with-current-buffer (jsonrpc-stderr-buffer server)
    (let ((text (buffer-substring-no-properties from (point-max))))
      (cond ((string-match-p "References in .* answered from the index shard" text) "index")
            ((string-match-p "needs? the AST" text) "ast")
            ((string-match-p "indexed with other flags" text) "flags")
            (t "?")))))

(defun s28-locations (xrefs)
  (sort (delete-dups
         (mapcar (lambda (xref)
                   (let ((location (xref-item-location xref)))
                     (format "%s:%s:%s"
                             (file-relative-name (xref-location-group location) s28-root)
                             (xref-location-line location)
                             (or (ignore-errors (xref-file-location-column location)) "?"))))
                 xrefs))
        #'string<))

(defun s28-ask ()
  "Ask `M-?' at point; return (MS PATH LOCATIONS), LOCATIONS a string on error."
  (let* ((server (eglot-current-server))
         (from (s28-log-end server))
         (identifier (xref-backend-identifier-at-point 'eglot))
         (t0 (current-time))
         (answer (condition-case err
                     (s28-locations (xref-backend-references 'eglot identifier))
                   (error (error-message-string err))))
         (ms (s28-ms t0)))
    (accept-process-output nil 0.2)     ; the log catches up with the reply
    (list ms (s28-path server from) answer)))

(defun s28-log-seconds (stamp)
  "Seconds since midnight of clangd's log STAMP \"HH:MM:SS.mmm\"."
  (pcase-let ((`(,h ,m ,s) (split-string stamp ":")))
    (+ (* 3600 (string-to-number h)) (* 60 (string-to-number m)) (string-to-number s))))

(defun s28-log-times (server)
  "From clangd's log: (LOADED ANSWERED RELATIONS), the first two in seconds since
midnight or nil: the index served after the shard load, the first answer from the
index; RELATIONS the prototype's first relations line or nil."
  (with-current-buffer (jsonrpc-stderr-buffer server)
    (let (loaded answered relations)
      (goto-char (point-min))
      (when (re-search-forward "after loading index from disk" nil t)
        (when (re-search-forward "^.\\[\\([0-9:.]+\\)\\] BackgroundIndex: serving version" nil t)
          (setq loaded (s28-log-seconds (match-string 1)))))
      (goto-char (point-min))
      (when (re-search-forward
             "^.\\[\\([0-9:.]+\\)\\] References in .* answered from the index shard" nil t)
        (setq answered (s28-log-seconds (match-string 1))))
      (goto-char (point-min))
      (when (re-search-forward "S28: \\([0-9]+ method.*\\)$" nil t)
        (setq relations (match-string 1)))
      (list loaded answered relations))))

(defun s28-cpu (server)
  "clangd's CPU time so far, as `ps' prints it."
  (string-trim (shell-command-to-string
                (format "ps -o time= -p %d" (process-id (jsonrpc--process server))))))

(defun s28-show (answer)
  (if (stringp answer) (format "ERROR %s" answer) (format "%d loc" (length answer))))

(defun s28-keep-log (server site run)
  (with-current-buffer (jsonrpc-stderr-buffer server)
    (write-region nil nil (expand-file-name (format "%s-r%s.log" site run) s28-logs)
                  nil 'silent)))

(defun s28-unsaved (expected)
  "Insert `s28-unsaved-line' after V1's line; return EXPECTED plus its location."
  (s28-goto "V1")
  (end-of-line)
  (insert "\n" s28-unsaved-line)
  (let ((line (line-number-at-pos)))
    (beginning-of-line)
    (search-forward "inner")
    (goto-char (match-beginning 0))
    (cons (format "src/s26_sites.cc:%d:%d" line (current-column)) expected)))

(defun s28-site (site run)
  "Open the source first; for V2 / V3 the header 20 s later; ask and repeat."
  (let* ((t0 (current-time))
         (source (s28-open "src/s26_sites.cc"))
         (connected (s28-ms t0))
         (server (with-current-buffer source (eglot-current-server)))
         (buffer (if (member site '("V2" "V3"))
                     (progn (s28-wait #'ignore 20)
                            (s28-open (nth 1 (assoc site s28-sites))))
                   source))
         (expected (nth 3 (assoc site s28-sites)))
         unsaved)
    (with-current-buffer buffer
      (if (equal site "U")
          (setq expected (s28-unsaved s28-inner-refs)
                unsaved (car expected))
        (s28-goto site))
      (let* ((asked (s28-ms t0))
             (first (s28-ask))
             (cpu (s28-cpu server))
             (repeat (s28-ask)))
        (pcase-let ((`(,loaded ,answered ,relations) (s28-log-times server)))
          (s28-say
           "r%s %s: asked at %d ms; first %d ms [%s] %s, %s; repeat %d ms [%s] %s; index answer %s; connect %d ms; cpu %s%s"
           run site asked (nth 0 first) (nth 1 first) (s28-show (nth 2 first))
           (cond ((stringp (nth 2 first)) "ERROR")
                 ((equal (sort (copy-sequence (nth 2 first)) #'string<)
                         (sort (copy-sequence expected) #'string<))
                  "as stock")
                 (t "DIFFERS from stock"))
           (nth 0 repeat) (nth 1 repeat) (s28-show (nth 2 repeat))
           (if (and loaded answered)
               (format "%.2f s after the shards loaded" (- answered loaded))
             (format "none (loaded %s)" (if loaded "seen" "not seen")))
           connected cpu
           (if unsaved
               (format "; unsaved call %s %s" unsaved
                       (if (and (listp (nth 2 first)) (member unsaved (nth 2 first)))
                           "IN the answer" "MISSING"))
             ""))
          (when relations (s28-say "  relations r%s %s: %s" run site relations))
          (unless (or (stringp (nth 2 first))
                      (equal (sort (copy-sequence (nth 2 first)) #'string<)
                             (sort (copy-sequence expected) #'string<)))
            (s28-say "  locs r%s %s: %s" run site (string-join (nth 2 first) " "))))))
    (s28-keep-log server site run)
    (dolist (b (list buffer source)) (with-current-buffer b (set-buffer-modified-p nil)))
    (eglot-shutdown server)))

(pcase s28-mode
  (`(,site ,run) (s28-site site run))
  (_ (error "s28: S28_MODE is %S" (getenv "S28_MODE"))))
