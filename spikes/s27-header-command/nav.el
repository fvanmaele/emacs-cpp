;;; nav.el --- S27 (T-204): a header opened first, after the shards load  -*- lexical-binding: t; -*-
;; Spike code, never promoted.  Run by run.sh: emacs -Q --batch with the shipped config
;; and the prototype clangd as `emacs-cpp-clangd-program' (the patched flags on).
;; Environment: S27_ROOT (the project copy), S27_OUT (log, appended), S27_CLANGD (the
;; prototype), S27_STATE (the preset state file), S27_LOGS (directory for clangd's
;; logs), S27_MODE ("index", or "SITE QUERY RUN").
;; A header site (H1, H2) asks at once after eglot connects, then every 2 s until the
;; answer is the expected one or 90 s pass after opening; a source site (V1, C1, C2)
;; asks once and repeats, as S26 did.  jsonrpc's request timeout is 300 s so a long
;; wait is measured, not cut.
(require 'init-test)
(init-test--load)
(require 'eglot)
(require 'xref)

(defvar s27-root (file-name-as-directory (getenv "S27_ROOT")))
(defvar s27-out (getenv "S27_OUT"))
(defvar s27-logs (getenv "S27_LOGS"))
(defvar s27-mode (split-string (getenv "S27_MODE")))

(setq jsonrpc-default-request-timeout 300)
(setq emacs-cpp-presets-state-file (getenv "S27_STATE"))
(setq emacs-cpp-clangd-program (getenv "S27_CLANGD"))
(advice-add 'emacs-cpp-presets--clangd-command :filter-return
            (lambda (command) (append command '("--log=verbose"))))

;; S26's answers from a source opened first (s26.log, run 1, both clangds alike).
(defconst s27-v1-refs
  '("include/rmo/ropt/fas.h:191:58" "include/rmo/ropt/fas.h:319:62"
    "include/rmo/ropt/fas.h:393:58" "include/rmo/ropt/metric.h:24:33"
    "include/rmo/ropt/metric.h:26:80" "include/rmo/ropt/metric.h:52:25"
    "include/rmo/ropt/metric.h:77:25" "include/rmo/ropt/solver.h:232:53"
    "src/s26_sites.cc:17:23" "staging/test/gradient.cc:194:36"
    "staging/test/positive_coarse.cc:261:56"))
(defconst s27-c1-refs
  '("include/rmo/gpe/residual.h:114:24" "include/rmo/gpe/residual.h:152:24"
    "include/rmo/gpe/residual.h:199:24" "include/rmo/ropt/fas.h:464:32"
    "include/rmo/ropt/fas.h:464:53" "include/rmo/ropt/metric.h:26:25"
    "include/rmo/ropt/oracle_coarse.h:121:71" "src/s26_sites.cc:18:23"
    "staging/test/gradient.cc:189:30" "staging/test/gradient.cc:207:41"
    "staging/test/gradient.cc:207:75" "staging/test/lumping.cc:399:73"
    "staging/test/lumping.cc:400:92"))

;; (NAME FILE REGEXP EXPECTED-DEF EXPECTED-REF); point goes to REGEXP's group 1.
(defconst s27-sites
  `(("H1" "include/rmo/ropt/metric.h" "virtual double \\(inner\\)("
     nil ,s27-v1-refs)
    ("H2" "include/rmo/ropt/metric.h" "std::sqrt(\\(inner\\)(v, v))"
     ("include/rmo/ropt/metric.h:24:33") nil)
    ("V1" "src/s26_sites.cc" "m\\.\\(inner\\)("
     ("include/rmo/ropt/metric.h:24:33") ,s27-v1-refs)
    ("C1" "src/s26_sites.cc" "m\\.\\(norm\\)("
     ("include/rmo/ropt/metric.h:26:25") ,s27-c1-refs)
    ("C2" "src/s26_sites.cc" "+ \\(free_control\\)("
     ("src/s26_sites.cc:10:7") ("src/s26_sites.cc:10:7" "src/s26_sites.cc:19:19"))))

(defun s27-say (fmt &rest args)
  (let ((line (apply #'format fmt args)))
    (princ (concat line "\n"))
    (write-region (concat line "\n") nil s27-out t 'silent)))

(defun s27-ms (t0) (round (* 1000 (float-time (time-subtract nil t0)))))

(defun s27-wait (pred seconds)
  "Wait until PRED is non-nil or SECONDS pass; return PRED's value."
  (let ((end (+ (float-time) seconds)) value)
    (while (and (not (setq value (funcall pred))) (< (float-time) end))
      (accept-process-output nil 0.05))
    value))

(defun s27-open (file)
  "Visit FILE of the copy; return its buffer once eglot manages it."
  (let ((buffer (find-file-noselect (expand-file-name file s27-root))))
    (with-current-buffer buffer
      (run-hooks 'post-command-hook)    ; `eglot-ensure' connects from it
      (unless (s27-wait #'eglot-current-server 120)
        (error "s27: no eglot server for %s" file)))
    buffer))

(defun s27-log-end (server)
  (with-current-buffer (jsonrpc-stderr-buffer server) (point-max)))

(defun s27-path (server from)
  "Which path the patched clangd's log names after FROM."
  (with-current-buffer (jsonrpc-stderr-buffer server)
    (let ((text (buffer-substring-no-properties from (point-max))))
      (cond ((string-match-p "answered from the index shard" text) "index")
            ((string-match-p "needs? the AST" text) "ast")
            ((string-match-p "indexed with other flags" text) "flags")
            (t "?")))))

(defun s27-locations (xrefs)
  (sort (delete-dups
         (mapcar (lambda (xref)
                   (let ((location (xref-item-location xref)))
                     (format "%s:%s:%s"
                             (file-relative-name (xref-location-group location) s27-root)
                             (xref-location-line location)
                             (or (ignore-errors (xref-file-location-column location)) "?"))))
                 xrefs))
        #'string<))

(defun s27-ask (query)
  "Ask QUERY at point; return (MS PATH LOCATIONS), LOCATIONS a string on error."
  (let* ((server (eglot-current-server))
         (from (s27-log-end server))
         (identifier (xref-backend-identifier-at-point 'eglot))
         (t0 (current-time))
         (answer (condition-case err
                     (s27-locations (if (equal query "def")
                                        (xref-backend-definitions 'eglot identifier)
                                      (xref-backend-references 'eglot identifier)))
                   (error (error-message-string err))))
         (ms (s27-ms t0)))
    (accept-process-output nil 0.2)     ; the log catches up with the reply
    (list ms (s27-path server from) answer)))

(defun s27-cpu (server)
  "clangd's CPU time so far, as `ps' prints it."
  (string-trim (shell-command-to-string
                (format "ps -o time= -p %d" (process-id (jsonrpc--process server))))))

(defun s27-show (answer)
  (if (stringp answer) (format "ERROR %s" answer) (format "%d loc" (length answer))))

(defun s27-expected (site query)
  (let ((entry (assoc site s27-sites)))
    (if (equal query "def") (nth 3 entry) (nth 4 entry))))

(defun s27-right-p (site query path answer)
  "Non-nil when ANSWER is SITE's expected one; H2 must come from the index."
  (and (equal answer (s27-expected site query))
       (or (not (equal site "H2")) (equal path "index"))))

(defun s27-keep-log (server site query run)
  (with-current-buffer (jsonrpc-stderr-buffer server)
    (write-region nil nil (expand-file-name (format "%s-%s-r%s.log" site query run) s27-logs)
                  nil 'silent)))

(defun s27-goto (site)
  (let ((regexp (nth 2 (assoc site s27-sites))))
    (goto-char (point-min))
    (unless (re-search-forward regexp nil t) (error "s27: %s not found" regexp))
    (goto-char (match-beginning 1))))

(defun s27-header (site query run)
  "Open the header first; ask until the answer is right or 90 s pass after opening."
  (let* ((t0 (current-time))
         (buffer (s27-open (nth 1 (assoc site s27-sites))))
         (connected (s27-ms t0))
         (asks 0) first right)
    (with-current-buffer buffer
      (s27-goto site)
      (while (and (not right) (< (s27-ms t0) 90000))
        (let* ((at (s27-ms t0))
               (reply (s27-ask query)))
          (setq asks (1+ asks))
          (unless first (setq first reply))
          (if (s27-right-p site query (nth 1 reply) (nth 2 reply))
              (setq right (list (s27-ms t0) (nth 1 reply) (s27-cpu (eglot-current-server))))
            (s27-say "  ask %s r%s %s %s at %d ms: %d ms [%s] %s" "proto" run site query
                     at (nth 0 reply) (nth 1 reply) (s27-show (nth 2 reply)))
            (s27-wait #'ignore 2))))
      (s27-say "proto r%s %s %s: first %d ms [%s] %s; %s; asks %d; connect %d ms"
               run site query (nth 0 first) (nth 1 first) (s27-show (nth 2 first))
               (if right
                   (format "RIGHT at %d ms from opening [%s], cpu %s"
                           (nth 0 right) (nth 1 right) (nth 2 right))
                 "NOT RIGHT within 90 s")
               asks connected)
      (s27-keep-log (eglot-current-server) site query run)
      (eglot-shutdown (eglot-current-server)))))

(defun s27-source (site query run)
  "Open the source; ask once and repeat, as S26 did."
  (let* ((t0 (current-time))
         (buffer (s27-open (nth 1 (assoc site s27-sites))))
         (connected (s27-ms t0)))
    (with-current-buffer buffer
      (s27-goto site)
      (pcase-let* ((`(,ms1 ,path1 ,answer1) (s27-ask query))
                   (cpu (s27-cpu (eglot-current-server)))
                   (`(,ms2 ,path2 ,answer2) (s27-ask query)))
        (s27-say "proto r%s %s %s: first %d ms [%s] %s, %s; repeat %d ms [%s] %s; connect %d ms; cpu %s"
                 run site query ms1 path1 (s27-show answer1)
                 (if (equal answer1 (s27-expected site query)) "same as S26" "DIFFERS from S26")
                 ms2 path2 (s27-show answer2) connected cpu)
        (unless (or (stringp answer1) (equal answer1 (s27-expected site query)))
          (s27-say "  locs r%s %s %s: %s" run site query (string-join answer1 " "))))
      (s27-keep-log (eglot-current-server) site query run)
      (eglot-shutdown (eglot-current-server)))))

(defun s27-index ()
  "Index the copy: wait until clangd's progress reporters stay empty for 30 s."
  (let* ((t0 (current-time))
         (buffer (s27-open "src/s26_sites.cc"))
         (server (with-current-buffer buffer (eglot-current-server)))
         (seen nil) (quiet nil))
    (while (let ((busy (> (hash-table-count (eglot--progress-reporters server)) 0)))
             (when busy (setq seen t quiet nil))
             (when (and seen (not busy) (not quiet)) (setq quiet (current-time)))
             (not (or (and quiet (> (float-time (time-subtract nil quiet)) 30))
                      (> (float-time (time-subtract nil t0)) 3600))))
      (accept-process-output nil 0.5))
    (s27-say "proto index: %s after %d s"
             (if quiet "progress ended" "NOT ENDED (3600 s cap)") (/ (s27-ms t0) 1000))
    (with-current-buffer (jsonrpc-stderr-buffer server)
      (write-region nil nil (expand-file-name "index.log" s27-logs) nil 'silent))
    (with-current-buffer buffer (eglot-shutdown server))
    (unless quiet (error "s27: indexing did not end"))))

(pcase s27-mode
  (`("index") (s27-index))
  (`(,(and site (or "H1" "H2")) ,query ,run) (s27-header site query run))
  (`(,site ,query ,run) (s27-source site query run))
  (_ (error "s27: S27_MODE is %S" (getenv "S27_MODE"))))
