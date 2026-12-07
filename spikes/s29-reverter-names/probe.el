;;; probe.el --- S29: buffers the reverter claims but never reverts  -*- lexical-binding: t; -*-

;;; Commentary:

;; Spike code for T-195 (RUN.md), never promoted.  probe.sh runs, in a fresh batch
;; Emacs each:
;;   (s29-cases RUN VARIANT)  VARIANT: base (the shipped reverter), r1 (one key
;;                            per buffer), r2 (covers only under the true root), r1r2,
;;                            r1hr2 (r1r2 with fswatch decoded as `utf-8-hfs-unix',
;;                            so the keys skip the composition), r1cr2 (r1r2 with
;;                            each record's folder part normalized once per call)
;;   (s29-bench RUN)          criterion 3: one filter call, 5000 records, 200 buffers,
;;                            once under an ASCII root, once under a decomposed one
;; RUN is the run's directory (its real path) as setup.py made it.

;;; Code:

(require 'cl-lib)
(require 'subr-x)
(require 'ucs-normalize)
(require 'init-test)
(init-test--load)
(require 'emacs-cpp-reverter)

;;;; Observation

(defvar s29-records nil "The fswatch paths the filter received, newest first.")
(defvar s29-by-reverter nil "The buffers the reverter reverted.")

(advice-add 'emacs-cpp-reverter--handle :before
            (lambda (_root _real-root records _overflowed)
              (dolist (record records)
                (push (emacs-cpp-reverter--path record) s29-records)))
            '((depth . -100)))  ; outermost: R1's override does not call it

(advice-add 'emacs-cpp-reverter--revert :around
            (lambda (orig buffer)
              (let ((result (funcall orig buffer)))
                (when (eq result 'reverted) (push buffer s29-by-reverter))
                result)))

(defun s29-show (string run)
  "STRING relative to RUN, every non-ASCII character as \\uXXXX."
  (let ((s (if (string-prefix-p run string) (substring string (length run)) string)))
    (mapconcat (lambda (c) (if (< c 128) (string c) (format "\\u%04X" c))) s "")))

;;;; Remedies (spike code)

(defvar s29-insensitive (make-hash-table :test #'equal)
  "Root -> whether its volume ignores letter case.")

(defun s29-insensitive-p (root)
  (let ((cached (gethash root s29-insensitive 'none)))
    (if (not (eq cached 'none))
        cached
      (puthash root (and (file-name-case-insensitive-p root) t) s29-insensitive))))

(defvar s29-compose t
  "Non-nil: `s29-normalize' composes non-ASCII paths; nil when fswatch's output is
decoded as `utf-8-hfs-unix' (variant r1h), which composes as Emacs's file names do.")

(defun s29-normalize (path insensitive)
  "PATH composed when it holds a non-ASCII character, case-folded if INSENSITIVE."
  (let ((p (if (and s29-compose (string-match-p "[^[:ascii:]]" path))
               (ucs-normalize-HFS-NFC-string path)
             path)))
    (if insensitive (downcase p) p)))

(defvar s29-folders nil
  "Variant r1c: a table folder -> its normalized form, for one filter call; nil
in the other variants.")

(defun s29-normalize-record (path insensitive)
  "PATH normalized as `s29-normalize' does; with `s29-folders', a non-ASCII
path's folder part is looked up there and only its last part is composed."
  (cond
   ((not (string-match-p "[^[:ascii:]]" path)) (if insensitive (downcase path) path))
   ((not s29-folders) (s29-normalize path insensitive))
   (t
    (let* ((slash (1+ (or (cl-position ?/ path :from-end t) -1)))
           (folder (substring path 0 slash)))
      (concat (or (gethash folder s29-folders)
                  (puthash folder (s29-normalize folder insensitive) s29-folders))
              (s29-normalize (substring path slash) insensitive))))))

(defvar s29-cache-folders nil "Non-nil: variant r1c.")

(defvar-local s29-key nil "R1: the buffer's key, set when the reverter adopts it.")

(defun s29-set-key ()
  "R1, after `emacs-cpp-reverter--adopt'."
  (setq s29-key (and emacs-cpp-reverter--root
                     (s29-normalize (file-truename buffer-file-name)
                                    (s29-insensitive-p emacs-cpp-reverter--root)))))

(defun s29-files-r1 ()
  "R1's table: key -> buffer."
  (let ((table (make-hash-table :test #'equal)))
    (dolist (buffer (buffer-list) table)
      (when-let* ((key (buffer-local-value 's29-key buffer)))
        (puthash key buffer table)))))

(defun s29-handle-r1 (orig root real-root records overflowed)
  "R1 in place of `emacs-cpp-reverter--handle' (ORIG for an overflow)."
  (if overflowed
      (funcall orig root real-root records overflowed)
    (when records
      (let ((insensitive (s29-insensitive-p root))
            (files (s29-files-r1))
            (s29-folders (and s29-cache-folders (make-hash-table :test #'equal))))
        (dolist (record records)
          (when-let* ((buffer (gethash (s29-normalize-record
                                        (emacs-cpp-reverter--path record) insensitive)
                                       files)))
            (emacs-cpp-reverter--enqueue-revert buffer)))))))

(defun s29-covered-root-r2 (orig buffer)
  "R2: no root when BUFFER's true name is not under the root's true name."
  (when-let* ((root (funcall orig buffer)))
    (let ((insensitive (s29-insensitive-p root)))
      (and (string-prefix-p
            (s29-normalize (file-name-as-directory (file-truename root)) insensitive)
            (s29-normalize (file-truename (buffer-file-name buffer)) insensitive))
           root))))

(defun s29-hfs-coding (process)
  "Variant r1h: decode PROCESS's output as Emacs decodes file names."
  (set-process-coding-system process 'utf-8-hfs-unix 'utf-8-unix)
  process)

(defun s29-variant (variant)
  (when (eq variant 'r1hr2)
    (setq s29-compose nil)
    (advice-add 'emacs-cpp-reverter--start :filter-return #'s29-hfs-coding))
  (when (eq variant 'r1cr2)
    (setq s29-cache-folders t))
  (when (memq variant '(r1 r1r2 r1hr2 r1cr2))
    (advice-add 'emacs-cpp-reverter--adopt :after #'s29-set-key)
    (advice-add 'emacs-cpp-reverter--handle :around #'s29-handle-r1))
  (when (memq variant '(r2 r1r2 r1hr2 r1cr2))
    (advice-add 'emacs-cpp-reverter--covered-root :around #'s29-covered-root-r2)))

;;;; Cases

(defun s29-case-list (run)
  "(NAME VISIT DISK) per case: the name visited, the file written on disk."
  (let ((p (lambda (name) (expand-file-name name run))))
    `(("C0" ,(funcall p "Proj/src/a.cc") ,(funcall p "Proj/src/a.cc"))
      ("C1" ,(funcall p "Proj/src/foo.cc") ,(funcall p "Proj/src/Foo.cc"))
      ("C2" ,(funcall p "proj2/src/d.cc") ,(funcall p "Proj2/src/d.cc"))
      ("C3" ,(funcall p "Proj/src/\u00e4.cc") ,(funcall p "Proj/src/a\u0308.cc"))
      ("C3e" ,(funcall p "Proj/src/\u00fc.cc") ,(funcall p "Proj/src/\u00fc.cc"))
      ("C4" ,(funcall p "Proj/src/\u00f6.cc") ,(funcall p "Proj/src/\u00f6.cc"))
      ("C5" ,(funcall p "Proj/link.cc") ,(funcall p "Proj/src/a2.cc"))
      ("C6" ,(funcall p "Proj/inc/b.h") ,(funcall p "Proj/include/b.h"))
      ("C6u" ,(funcall p "Proj/gen/x.h") ,(funcall p "Proj/out/gen/x.h"))
      ("C7" ,(funcall p "Proj/ext/c.h") ,(funcall p "outside/c.h"))
      ("C8" ,(funcall p "Proj\u00dc/src/e.cc") ,(funcall p "ProjU\u0308/src/e.cc")))))

(defun s29-write-outside (disk text)
  "Write TEXT to DISK from another process, as a build or checkout does."
  (unless (eql 0 (call-process "python3" nil nil nil "-I" "-c"
                               "import sys; open(sys.argv[1], 'w').write(sys.argv[2])"
                               disk text))
    (error "S29: could not write %s" disk)))

(defun s29-wait-text (buffer text seconds)
  "Seconds until BUFFER holds TEXT, or nil after SECONDS."
  (let ((start (float-time)) done)
    (while (and (not (setq done (equal (with-current-buffer buffer (buffer-string)) text)))
                (< (- (float-time) start) seconds))
      (accept-process-output nil 0.02))
    (and done (- (float-time) start))))

(defun s29-cases (run variant)
  "Visit every case's file under VARIANT, change each from outside, print a line each."
  (setq run (file-name-as-directory run))
  (s29-variant variant)
  (let ((ue (expand-file-name "Proj/src/\u00fc.cc" run)))
    (unless (file-exists-p ue)
      (write-region "// C3e\n" nil ue nil 'silent)))
  (let* ((cases (s29-case-list run))
         (buffers (mapcar (lambda (c) (and (file-exists-p (nth 1 c))
                                           (find-file-noselect (nth 1 c))))
                          cases)))
    ;; fswatch starts with the first buffer of each root; FSEvents needs a moment.
    (accept-process-output nil 2)
    (cl-loop
     for (name visit disk) in cases
     for buffer in buffers
     for text = (format "// %s %s %s\n" name variant (float-time))
     do (setq s29-records nil s29-by-reverter nil)
        (if (not (file-exists-p visit))
            ;; A case-sensitive volume, or names kept as bytes (Arch): the name
            ;; visited is another file than the one on disk.
            (message "S29 %s %-4s n/a visited %s: no such file on this volume"
                     variant name (s29-show visit run))
        (s29-write-outside disk text)
        (let* ((seconds (s29-wait-text buffer text 7.5))
               (who (cond ((not seconds) "never")
                          ((memq buffer s29-by-reverter) "reverter")
                          (t "auto-revert"))))
          (accept-process-output nil 0.3)  ; late records of this write
          (message "S29 %s %-4s %-3s visited %s | buffer %s | covers %s | root %s | %s %s | records %s"
                   variant name
                   (if (and seconds (< seconds (if (equal who "reverter") 2 7))) "ok" "MISS")
                   (s29-show visit run)
                   (s29-show (buffer-file-name buffer) run)
                   (if (emacs-cpp-reverter-covers-p buffer) "t" "nil")
                   (let ((root (buffer-local-value 'emacs-cpp-reverter--root buffer)))
                     (if root (s29-show root run) "-"))
                   who (if seconds (format "%.2fs" seconds) "")
                   (mapconcat (lambda (p) (s29-show p run))
                              (delete-dups (reverse s29-records)) ", ")))))
    (dolist (buffer (delq nil buffers))
      (let ((kill-buffer-query-functions nil)) (kill-buffer buffer)))))

;;;; Bench (criterion 3)

(defun s29-median (xs) (nth (/ (length xs) 2) (sort xs #'<)))

(defun s29-ms (xs) (mapconcat (lambda (x) (format "%.1f" (* 1000 x))) xs " "))

(defun s29-time (fn)
  "FN's times, 5 runs after a warm-up, the revert queue stubbed."
  (cl-letf (((symbol-function 'emacs-cpp-reverter--enqueue-revert) #'ignore))
    (funcall fn)
    (cl-loop repeat 5 collect (progn (garbage-collect) (car (benchmark-call fn))))))

(defun s29-bench-root (run dir)
  "Bench the handlers under the root RUN/DIR (made by Emacs, so a non-ASCII name
is decomposed on disk); the records name its paths as fswatch reports them."
  (let* ((root (expand-file-name dir run))
         (names (cl-loop for i below 200 collect (format "src/f%03d.cc" i))))
    (make-directory (expand-file-name "src" root) t)
    (unless (file-directory-p (expand-file-name ".git" root))
      (call-process "git" nil nil nil "init" "-q" root))
    (dolist (name names)
      (write-region (format "// %s\n" name) nil (expand-file-name name root) nil 'silent))
    (let* ((adopt-times
            (cl-loop for name in names
                     collect (let ((start (float-time)))
                               (find-file-noselect (expand-file-name name root))
                               (- (float-time) start))))
           (buffer (get-file-buffer (expand-file-name (car names) root)))
           (key-times
            (with-current-buffer buffer
              (cl-loop repeat 200 collect (let ((start (float-time)))
                                            (s29-set-key)
                                            (- (float-time) start)))))
           (adopted-root (buffer-local-value 'emacs-cpp-reverter--root buffer))
           (real-root (file-name-as-directory (file-truename adopted-root)))
           ;; fswatch reports the bytes on disk: a decomposed root stays so.
           (reported-root (if (and (eq system-type 'darwin)
                                   (string-match-p "[^[:ascii:]]" real-root))
                              (ucs-normalize-HFS-NFD-string real-root)
                            real-root))
           ;; 200 records name the buffers' files, 4800 a build's output in 48
           ;; folders.
           (records (append
                     (mapcar (lambda (n) (concat reported-root n " Updated,IsFile")) names)
                     (cl-loop for i below 4800
                              collect (format "%sbuild/obj/d%02d/f%04d.o Created,IsFile"
                                              reported-root (/ i 100) i))))
           (bytes (encode-coding-string (mapconcat #'identity records "\0") 'utf-8-unix))
           (decoded-hfs (decode-coding-string bytes 'utf-8-hfs-unix))
           (records-hfs (split-string decoded-hfs "\0"))
           (found (lambda (fn)
                    (let (queued)
                      (cl-letf (((symbol-function 'emacs-cpp-reverter--enqueue-revert)
                                 (lambda (b) (push b queued))))
                        (funcall fn))
                      (length (delete-dups queued)))))
           (base-fn (lambda () (emacs-cpp-reverter--handle adopted-root real-root records nil)))
           (r1-fn (lambda () (s29-handle-r1 #'ignore adopted-root real-root records nil)))
           (r1h-fn (lambda () (let ((s29-compose nil))
                                (s29-handle-r1 #'ignore adopted-root real-root
                                               records-hfs nil))))
           (r1c-fn (lambda () (let ((s29-cache-folders t))
                                (s29-handle-r1 #'ignore adopted-root real-root
                                               records nil)))))
      (message "S29 bench %s: buffers %d, records %d, the root on disk %s"
               dir (length (emacs-cpp-reverter--buffers adopted-root)) (length records)
               (s29-show reported-root run))
      (dolist (row `(("shipped handler" ,base-fn) ("R1 handler" ,r1-fn)
                     ("R1h handler (records decoded as utf-8-hfs)" ,r1h-fn)
                     ("R1c handler (folder part once per call)" ,r1c-fn)))
        (let ((times (s29-time (nth 1 row))))
          (message "S29 bench %s: %s median %.1f ms (%s), buffers found %d"
                   dir (car row) (* 1000 (s29-median (copy-sequence times))) (s29-ms times)
                   (funcall found (nth 1 row)))))
      (dolist (coding '(utf-8-unix utf-8-hfs-unix))
        (let ((times (s29-time (lambda () (decode-coding-string bytes coding)))))
          (message "S29 bench %s: decoding the call's %d bytes as %s median %.1f ms (%s)"
                   dir (length bytes) coding (* 1000 (s29-median (copy-sequence times)))
                   (s29-ms times))))
      (message "S29 bench %s: R1 key at adoption median %.3f ms; a visit median %.1f ms"
               dir (* 1000 (s29-median key-times)) (* 1000 (s29-median adopt-times))))))

(defun s29-bench (run)
  "Criterion 3 under an ASCII root and under a decomposed one."
  (setq run (file-name-as-directory run))
  (advice-add 'emacs-cpp-reverter--adopt :after #'s29-set-key)
  (s29-bench-root run "Bench/")
  (s29-bench-root run "Bench\u00dc/"))

(provide 's29-probe)
;;; probe.el ends here
