;;; emacs-cpp-reverter.el --- project buffers follow their files through fswatch  -*- lexical-binding: t; -*-

;;; Commentary:

;; A buffer without unsaved edits follows its file when a program outside Emacs
;; changes it (`git checkout' in a shell): eglot gives the server a buffer's text in
;; place of its file, so a stale buffer misleads clangd (D-147).  In a project root
;; (version control or a .projectile file, D-163) one patched fswatch (D-109) per
;; root reports the changes; its filter queues the root's buffers, shown ones first,
;; and timer steps revert the unedited ones, 0.05 s of reverting per step, so Emacs
;; reads input between them: reverting a checkout in one filter call blocked Emacs
;; 0.30 s on Arch (T-128, D-153, D-166, D-167; DESIGN "The reverter as built"; S20
;; `fswatch-chunked' PASS on both machines).
;;
;; Reverting holds diff-hl's revert hook back; VC state and diff-hl's marks follow
;; for a shown buffer in the next step, ahead of the remaining reverts (D-169), one
;; buffer per step, and for a hidden buffer when a window shows it: per-buffer VC refreshes after a large checkout
;; froze Emacs for seconds on the Mac (O-78).  A step never runs inside another
;; (D-156 (e), D-161 (p)): Emacs runs filters and timers while a revert's send to a
;; busy server waits (O-79).  Edited and deleted files'
;; buffers are kept and named in a message (D-151, D-152); an edited one is asked
;; about as CLion asks, load / keep / diff, once a window of the focused frame
;; shows it (D-191); an overflow or an fswatch
;; that dies is warned about, never hidden.  Buffers it does not cover are left to
;; auto-revert (init-project), which asks `emacs-cpp-reverter-covers-p'.
;;
;; A buffer is found by one key, set when the reverter adopts it: its file's true
;; name, composed when non-ASCII, lower case when the root's volume ignores case;
;; fswatch's paths are keyed the same way.  So a file visited in another case, a
;; non-ASCII name Emacs wrote decomposed on the Mac, or a link inside the root still
;; reverts; a file whose true name is outside the root's is auto-revert's (D-268, S29).

;;; Code:

(require 'cl-lib)
(require 'subr-x)
(require 'ucs-normalize)
(require 'emacs-cpp-fswatch)

(declare-function projectile-root-local "projectile" (dir))
(declare-function projectile-root-marked "projectile" (dir))
(declare-function projectile-root-bottom-up "projectile" (dir &optional list))
(declare-function diff-hl-update "diff-hl" ())
(declare-function ediff-current-file "ediff" ())

(defconst emacs-cpp-reverter-latency 0.1
  "Seconds fswatch gathers events before it writes them (its -l).")

(defconst emacs-cpp-reverter-exclude '("/\\.git/")
  "Regexps of paths fswatch does not report (its -e): git's own churn.")

(defconst emacs-cpp-reverter-budget 0.05
  "Seconds of reverting per step before Emacs reads input again (D-167).
S20 `fswatch-chunked': 0.5 - 3.6 ms per revert, Emacs blocked at most 0.18 s.")

(defconst emacs-cpp-reverter-pause 0.01
  "Seconds between two steps while either queue holds a buffer (D-167, D-169).")

(defconst emacs-cpp-reverter-step 0.05
  "Seconds to the first step when a shown buffer is queued with no step due, and
before a step that met a running one tries again (D-153).")

(defvar emacs-cpp-reverter--roots (make-hash-table :test #'equal)
  "Root, as buffers visit it, with its slash -> its fswatch process.")

(defvar-local emacs-cpp-reverter--root nil
  "The root whose fswatch reverts this buffer, or nil.")
;; The buffer's state survives a major-mode change (`M-x c++-mode' in a header):
;; the reverter follows files, not modes (D-242).
(put 'emacs-cpp-reverter--root 'permanent-local t)

(defvar-local emacs-cpp-reverter--key nil
  "The key fswatch's paths find this buffer by (D-268), from
`emacs-cpp-reverter--key-of'.")
(put 'emacs-cpp-reverter--key 'permanent-local t)

(defvar emacs-cpp-reverter--folds (make-hash-table :test #'equal)
  "Real root, with its slash -> t if its volume ignores case, else `keeps'.")

(defvar-local emacs-cpp-reverter--stale nil
  "Non-nil: reverted while hidden; VC state and marks wait until a window shows it.")
(put 'emacs-cpp-reverter--stale 'permanent-local t)

(defvar emacs-cpp-reverter--reverts nil
  "Buffers waiting for a revert step, next first; shown ones in front (D-167).")

(defvar emacs-cpp-reverter--kept nil
  "(BUFFER . WHY) not reverted since the revert queue was last empty, newest first.")

(defvar emacs-cpp-reverter--queue nil
  "Shown reverted buffers waiting for VC state and marks, oldest last.")

(defvar emacs-cpp-reverter--timer nil
  "The one-shot timer of the next step, or nil.")

(defvar emacs-cpp-reverter--busy nil
  "Non-nil while a step runs (D-156 (e), D-161 (p)).")

(defvar emacs-cpp-reverter--conflicts nil
  "Buffers with unsaved edits whose files changed on disk, to be asked (D-191).")

(defvar-local emacs-cpp-reverter--answered nil
  "The file's modification time when this buffer's question was last answered
with keep or diff: the same change is not asked again (D-191).")
(put 'emacs-cpp-reverter--answered 'permanent-local t)

(defvar emacs-cpp-reverter--asking nil
  "Non-nil while a question is asked: one at a time (D-191).")

(defvar emacs-cpp-reverter--ask-timer nil
  "The timer of the next look for a question to ask, or nil.")

(defconst emacs-cpp-reverter-ask-idle 1
  "Seconds without input before a shown buffer is asked (D-191).")

;;;; Which buffers

(defun emacs-cpp-reverter--set-option (symbol value)
  "Set SYMBOL to VALUE and apply it at once (D-163 (b))."
  (set-default-toplevel-value symbol value)
  (emacs-cpp-reverter--rescan))

(defcustom emacs-cpp-revert-project-buffers t
  "Non-nil: one fswatch per project root reverts its unedited buffers (T-128).
nil: auto-revert covers project buffers too, polled every 5 s on the Mac, with a
VC refresh per reverted buffer (O-78).  For one project, its .dir-locals.el,
((nil . ((emacs-cpp-revert-project-buffers . nil)))); it applies to buffers
visited after it.  Set from Customize it applies at once (D-163 (b))."
  :type 'boolean
  :safe #'booleanp
  :initialize #'custom-initialize-default
  :set #'emacs-cpp-reverter--set-option
  :group 'tools)

(defun emacs-cpp-reverter-root (dir)
  "Return the root the reverter watches for DIR, with its slash, or nil.
Version control or a .projectile file, the tree's rule too (D-070, D-163 (a)):
projectile's first three ways, in its order; a directory it takes for a project
by another marker (deal.II's install has a Makefile) has none."
  (require 'projectile)
  (when-let* ((root (or (projectile-root-local dir)
                        (projectile-root-marked dir)      ; .projectile
                        (projectile-root-bottom-up dir)))) ; .git and the like
    (file-name-as-directory (expand-file-name root))))

(defun emacs-cpp-reverter--folds-p (real-root)
  "Non-nil if the volume of REAL-ROOT (a true name, with its slash) ignores case.
Asked once per root: the answer goes into every key of its buffers and records."
  (let ((known (gethash real-root emacs-cpp-reverter--folds)))
    (unless known
      (setq known (if (file-name-case-insensitive-p real-root) t 'keeps))
      (puthash real-root known emacs-cpp-reverter--folds))
    (eq known t)))

(defun emacs-cpp-reverter--normalize (name folds)
  "Return NAME composed (NFC) if it is non-ASCII, in lower case if FOLDS.
Emacs on the Mac writes a non-ASCII name decomposed and reads it back composed;
fswatch reports the bytes on disk (S29 C3e, C8)."
  (let ((name (if (string-match-p "[^[:ascii:]]" name)
                  (ucs-normalize-NFC-string name)
                name)))
    (if folds (downcase name) name)))

(defun emacs-cpp-reverter--key-of (file real-root)
  "Return the key of FILE, a true name under REAL-ROOT (D-268)."
  (emacs-cpp-reverter--normalize file (emacs-cpp-reverter--folds-p real-root)))

(defun emacs-cpp-reverter--cover (buffer)
  "Return (ROOT . KEY) if the reverter would follow BUFFER's file, else nil.
ROOT as BUFFER visits it, with its slash; KEY its file's true name, normalized.
A file whose true name is not under the root's (a link out of the root) is left
to auto-revert: the root's fswatch never sees it (S29 C7, D-268)."
  (with-current-buffer buffer
    (when-let* ((file buffer-file-name)
                ((and emacs-cpp-revert-project-buffers (not (file-remote-p file))))
                (root (emacs-cpp-reverter-root (file-name-directory file)))
                (real-root (file-name-as-directory (file-truename root)))
                (key (emacs-cpp-reverter--key-of (file-truename file) real-root))
                ((string-prefix-p (emacs-cpp-reverter--key-of real-root real-root) key)))
      (cons root key))))

(defun emacs-cpp-reverter-covers-p (buffer)
  "Non-nil if the reverter follows BUFFER's file, nil if auto-revert does.
The default of `global-auto-revert-ignore-buffer' (init-project).  auto-revert asks
once, when it adds a buffer, maybe before `find-file-hook' has the reverter adopt
it, so this answers \"would cover\", not \"has adopted\"."
  (and (emacs-cpp-reverter--cover buffer) t))

(defun emacs-cpp-reverter--buffers (root &optional except)
  "Return the live buffers ROOT's fswatch reverts, but EXCEPT."
  (cl-loop for buffer in (buffer-list)
           when (and (not (eq buffer except))
                     (equal (buffer-local-value 'emacs-cpp-reverter--root buffer) root))
           collect buffer))

(defun emacs-cpp-reverter--adopt ()
  "Follow the current buffer's file if covered; start its root's fswatch if none.
On `find-file-hook' and `after-set-visited-file-name-hook'."
  (pcase-let ((`(,root . ,key) (emacs-cpp-reverter--cover (current-buffer))))
    (unless (equal root emacs-cpp-reverter--root)
      (emacs-cpp-reverter--release))
    (when root
      ;; Set at each visit: a new name (`set-visited-file-name') gets a new key.
      (setq emacs-cpp-reverter--root root
            emacs-cpp-reverter--key key)
      (unless (process-live-p (gethash root emacs-cpp-reverter--roots))
        (puthash root (emacs-cpp-reverter--start root) emacs-cpp-reverter--roots)))))

(defun emacs-cpp-reverter--release ()
  "Stop following the current buffer's file; with the root's last buffer its fswatch.
On `kill-buffer-hook'."
  (when-let* ((root emacs-cpp-reverter--root))
    (setq emacs-cpp-reverter--root nil
          emacs-cpp-reverter--key nil
          emacs-cpp-reverter--stale nil
          emacs-cpp-reverter--queue (delq (current-buffer) emacs-cpp-reverter--queue)
          emacs-cpp-reverter--reverts (delq (current-buffer) emacs-cpp-reverter--reverts)
          emacs-cpp-reverter--kept (assq-delete-all (current-buffer) emacs-cpp-reverter--kept)
          emacs-cpp-reverter--conflicts (delq (current-buffer) emacs-cpp-reverter--conflicts))
    (unless (emacs-cpp-reverter--buffers root (current-buffer))
      (emacs-cpp-reverter--stop root))))

(defun emacs-cpp-reverter--rescan ()
  "Adopt every covered file buffer and release the others; then auto-revert asks
`emacs-cpp-reverter-covers-p' again for every buffer (off and on: it adds buffers
when it starts and only then)."
  (dolist (buffer (buffer-list))
    (when (buffer-file-name buffer)
      (with-current-buffer buffer (emacs-cpp-reverter--adopt))))
  (when (bound-and-true-p global-auto-revert-mode)
    (global-auto-revert-mode -1)
    (global-auto-revert-mode 1)))

;;;; Processes

(defun emacs-cpp-reverter--start (root)
  "Start the fswatch reverting ROOT's buffers; return it."
  (let ((real-root (file-name-as-directory (file-truename root))))
    (emacs-cpp-fswatch-start
     (format "emacs-cpp-reverter %s" root) root
     (emacs-cpp-fswatch-command real-root emacs-cpp-reverter-latency
                                emacs-cpp-reverter-exclude)
     (emacs-cpp-reverter--filter root real-root)
     "its buffers no longer follow their files; `M-x emacs-cpp-reverter-restart' \
starts it again")))

(defun emacs-cpp-reverter--stop (root)
  "Stop ROOT's fswatch."
  (when-let* ((process (gethash root emacs-cpp-reverter--roots)))
    (emacs-cpp-fswatch-stop process))
  (remhash root emacs-cpp-reverter--roots))

(defun emacs-cpp-reverter-processes ()
  "Return the live fswatch processes of the reverter."
  (cl-loop for process being the hash-values of emacs-cpp-reverter--roots
           when (process-live-p process) collect process))

(defun emacs-cpp-reverter-restart ()
  "Start the fswatch of every root a buffer follows again."
  (interactive)
  (dolist (root (hash-table-keys emacs-cpp-reverter--roots))
    (emacs-cpp-reverter--stop root))
  (clrhash emacs-cpp-reverter--folds)
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (setq emacs-cpp-reverter--root nil
            emacs-cpp-reverter--key nil)))
  (emacs-cpp-reverter--rescan))

;;;; Reverting

(defun emacs-cpp-reverter--path (record)
  "Return RECORD's path: all before its last space (paths may hold spaces)."
  (substring record 0 (cl-position ?\s record :from-end t)))

(defun emacs-cpp-reverter--revert (buffer)
  "Revert BUFFER if its file is newer and it has no unsaved edits.
Return `reverted', `edited' or `deleted' for a buffer kept as it is (D-151 (2b),
D-152: `revert-buffer' signals for a missing file), or nil when the file is not
newer."
  (with-current-buffer buffer
    (cond
     ((verify-visited-file-modtime buffer) nil)
     ((buffer-modified-p) 'edited)
     ((not (file-readable-p buffer-file-name)) 'deleted)
     (t
      ;; diff-hl's hook is buffer-local; its marks wait with VC's state (D-153).
      (let ((after-revert-hook (remq 'diff-hl-update-once after-revert-hook)))
        (revert-buffer t t t))
      (if (get-buffer-window buffer t)  ; any frame, visible or not (D-162 (b))
          (emacs-cpp-reverter--enqueue buffer)
        (setq emacs-cpp-reverter--stale t))
      'reverted))))

(defun emacs-cpp-reverter--message (kept)
  "One message naming KEPT, (BUFFER . WHY) not reverted, newest first.
An edited buffer the focused frame shows is left out: it is asked (D-191)."
  (let* ((names (lambda (why)
                  (cl-loop for (buffer . reason) in (reverse kept)
                           when (and (eq reason why)
                                     (not (and (eq why 'edited)
                                               (emacs-cpp-reverter--focused-window buffer))))
                           collect (buffer-name buffer))))
         (edited (funcall names 'edited))
         (deleted (funcall names 'deleted))
         (parts (delq nil
                      (list (and edited
                                 (format "%d %s with unsaved edits changed on disk: %s"
                                         (length edited)
                                         (if (cdr edited) "buffers" "buffer")
                                         (string-join edited ", ")))
                            (and deleted
                                 (format "%d %s deleted on disk: %s"
                                         (length deleted)
                                         (if (cdr deleted) "buffers' files" "buffer's file")
                                         (string-join deleted ", ")))))))
    (when parts
      (message "%s" (string-join parts "; ")))))

(defun emacs-cpp-reverter--warn-overflow (root)
  (display-warning
   'emacs-cpp
   (format "fswatch for %s overflowed: changes were lost; every buffer of the \
project was checked against its file" root)
   :warning))

(defun emacs-cpp-reverter--enqueue-revert (buffer)
  "Queue BUFFER for a revert step; a buffer a window shows goes first (D-167)."
  (unless (memq buffer emacs-cpp-reverter--reverts)
    (if (get-buffer-window buffer t)
        (push buffer emacs-cpp-reverter--reverts)
      (setq emacs-cpp-reverter--reverts
            (nconc emacs-cpp-reverter--reverts (list buffer)))))
  (emacs-cpp-reverter--arm emacs-cpp-reverter-pause))

(defun emacs-cpp-reverter--files ()
  "Return a table of the reverter's buffers' keys -> their buffer.
One pass over the buffers per filter call; `get-file-buffer' walked them all
for every record (a filter call of 5000 records, 200 buffers: 57 -> 36 - 42 ms)."
  (let ((table (make-hash-table :test #'equal)))
    (dolist (buffer (buffer-list) table)
      (when-let* (((buffer-local-value 'emacs-cpp-reverter--root buffer))
                  (key (buffer-local-value 'emacs-cpp-reverter--key buffer)))
        (puthash key buffer table)))))

(defun emacs-cpp-reverter--named (records real-root)
  "Return the reverter's buffers whose files RECORDS name, in the records' order.
RECORDS are fswatch's, their paths under REAL-ROOT spelled as on disk; a path is
found by its key (D-268).  Only a record whose folder holds a buffer is keyed: a
build's burst names thousands of files in folders no buffer visits.  Each
folder is keyed once per call (S29 run 5, 5000 records over 200 buffers: 5.4 ms
so, 14.0 ms keying every record, `downcase' alone 3.5 ms; T-251)."
  (let* ((files (emacs-cpp-reverter--files))
         (folds (emacs-cpp-reverter--folds-p real-root))
         (watched (make-hash-table :test #'equal))   ; the buffers' folders' keys
         (folders (make-hash-table :test #'equal))   ; a record's folder -> key or `none'
         ;; fswatch's paths are local, as every covered buffer is (never remote):
         ;; cutting them needs no file name handler, which `file-name-directory'
         ;; would otherwise look up for every record.
         (file-name-handler-alist nil)
         found)
    (maphash (lambda (key _) (puthash (file-name-directory key) t watched)) files)
    (dolist (record records (nreverse found))
      (let* ((path (emacs-cpp-reverter--path record))
             (folder (file-name-directory path))
             (key (or (gethash folder folders)
                      (puthash folder
                               (let ((normal (emacs-cpp-reverter--normalize folder folds)))
                                 (if (gethash normal watched) normal 'none))
                               folders))))
        (unless (eq key 'none)
          (when-let* ((buffer (gethash
                               (concat key (emacs-cpp-reverter--normalize
                                            (file-name-nondirectory path) folds))
                               files)))
            (push buffer found)))))))

(defun emacs-cpp-reverter--handle (root real-root records overflowed)
  "Queue the buffers whose files RECORDS name (paths fswatch reports under
REAL-ROOT) for reverting (`emacs-cpp-reverter--named').
OVERFLOWED: changes were lost, so every buffer of ROOT is queued."
  (dolist (buffer (if overflowed
                      (emacs-cpp-reverter--buffers root)
                    (and records (emacs-cpp-reverter--named records real-root))))
    (emacs-cpp-reverter--enqueue-revert buffer)))

(defun emacs-cpp-reverter--filter (root real-root)
  "Return the process filter of ROOT's fswatch, which reports REAL-ROOT's paths.
It only queues buffers (about 1 ms for a 190-file checkout, S20); the timer's
steps revert them (D-167)."
  (emacs-cpp-fswatch-filter
   (lambda (records overflowed)
     (emacs-cpp-reverter--handle root real-root records overflowed))
   (lambda () (emacs-cpp-reverter--warn-overflow root))))

;;;; Steps: reverts, then VC state and marks (D-153, D-167)

(defun emacs-cpp-reverter--refresh (buffer)
  "VC state, then diff-hl's marks, of BUFFER."
  (with-current-buffer buffer
    (setq emacs-cpp-reverter--stale nil)
    (vc-refresh-state)
    (when (bound-and-true-p diff-hl-mode)
      (diff-hl-update))))

(defun emacs-cpp-reverter--arm (delay)
  "Run the next step after DELAY seconds, unless one is due or runs.
A running step arms the next itself, at the delay its queues call for."
  (unless (or emacs-cpp-reverter--timer emacs-cpp-reverter--busy)
    (setq emacs-cpp-reverter--timer
          (run-with-timer delay nil #'emacs-cpp-reverter--step))))

(defun emacs-cpp-reverter--enqueue (buffer)
  "Queue the shown reverted BUFFER for its VC state and marks."
  (unless (memq buffer emacs-cpp-reverter--queue)
    (push buffer emacs-cpp-reverter--queue))
  (emacs-cpp-reverter--arm emacs-cpp-reverter-step))

(defun emacs-cpp-reverter--revert-step ()
  "Revert queued buffers until `emacs-cpp-reverter-budget' is spent, one at least.
With the queue empty, one message names the buffers kept since it last was."
  (let ((start (float-time)))
    (while (and emacs-cpp-reverter--reverts
                (progn
                  (let ((buffer (pop emacs-cpp-reverter--reverts)))
                    (when (buffer-live-p buffer)
                      (pcase (emacs-cpp-reverter--revert buffer)
                        ((and why (or 'edited 'deleted))
                         (when (eq why 'edited)
                           (emacs-cpp-reverter--conflict buffer))
                         (unless (assq buffer emacs-cpp-reverter--kept)
                           (push (cons buffer why) emacs-cpp-reverter--kept))))))
                  (< (- (float-time) start) emacs-cpp-reverter-budget)))))
  (unless emacs-cpp-reverter--reverts
    (let ((kept emacs-cpp-reverter--kept))
      (setq emacs-cpp-reverter--kept nil)
      (emacs-cpp-reverter--message kept))))

(defun emacs-cpp-reverter--step ()
  "Refresh one shown reverted buffer or, none waiting, revert for one budget.
One kind of work per step: both in one pass of Emacs's timers blocked it up to
0.18 s (S20, 0116, 0117, D-168).  The refresh goes first, so the buffers on screen
have their branch and marks before the hidden ones their text (D-169, 0121).
Reached inside a running step (a revert's send to a busy server waits and Emacs
runs timers), it only arms again (D-156 (e), D-161 (p))."
  (setq emacs-cpp-reverter--timer nil)
  (if emacs-cpp-reverter--busy
      ;; Not armed by this module while busy; a timer from before the step.
      (setq emacs-cpp-reverter--timer
            (run-with-timer emacs-cpp-reverter-step nil #'emacs-cpp-reverter--step))
    (unwind-protect
        (let ((emacs-cpp-reverter--busy t))
          (if-let* ((next (car (last emacs-cpp-reverter--queue))))
              (progn
                (setq emacs-cpp-reverter--queue (butlast emacs-cpp-reverter--queue))
                (when (buffer-live-p next)
                  (emacs-cpp-reverter--refresh next)))
            (when emacs-cpp-reverter--reverts
              (emacs-cpp-reverter--revert-step))))
      ;; Also after an error, so the rest of the queues is not stranded.
      (when (or emacs-cpp-reverter--queue emacs-cpp-reverter--reverts)
        (emacs-cpp-reverter--arm emacs-cpp-reverter-pause)))))

(defun emacs-cpp-reverter--on-show (frame)
  "Refresh each stale buffer FRAME's windows show.
On `window-buffer-change-functions'; a buffer waiting for its question is asked
soon after (D-191)."
  (dolist (window (window-list frame 'no-minibuf))
    (let ((buffer (window-buffer window)))
      (when (buffer-local-value 'emacs-cpp-reverter--stale buffer)
        (emacs-cpp-reverter--refresh buffer))
      (when (memq buffer emacs-cpp-reverter--conflicts)
        (emacs-cpp-reverter--ask-soon 0)))))

;;;; Edited buffers whose files changed: asked as CLion asks (D-191)

(defun emacs-cpp-reverter--file-time (buffer)
  "Modification time of BUFFER's file on disk, or nil."
  (file-attribute-modification-time (file-attributes (buffer-file-name buffer))))

(defun emacs-cpp-reverter--on-undone ()
  "Revert this buffer once it is unmodified while its file is newer (D-279).
Buffer-local on `post-command-hook' from the moment the buffer is kept for its
edits: undoing them all leaves it unmodified with the old file's text, which no
file change would reload.  Gone once the buffer is unmodified: saved, reverted
or undone."
  (unless (buffer-modified-p)
    (remove-hook 'post-command-hook #'emacs-cpp-reverter--on-undone t)
    (unless (verify-visited-file-modtime)
      (emacs-cpp-reverter--enqueue-revert (current-buffer)))))
(put 'emacs-cpp-reverter--on-undone 'permanent-local-hook t) ; a mode change keeps it

(defun emacs-cpp-reverter--conflict (buffer)
  "Note BUFFER, edited, whose file changed on disk, for its question.
A change already answered (keep, diff) is not asked again.  Watched for its
edits undone (D-279)."
  (with-current-buffer buffer
    (add-hook 'post-command-hook #'emacs-cpp-reverter--on-undone nil t))
  (unless (equal (emacs-cpp-reverter--file-time buffer)
                 (buffer-local-value 'emacs-cpp-reverter--answered buffer))
    (cl-pushnew buffer emacs-cpp-reverter--conflicts)
    (when (emacs-cpp-reverter--focused-window buffer)
      (emacs-cpp-reverter--ask-soon emacs-cpp-reverter-ask-idle))))

(defun emacs-cpp-reverter--focused-window (buffer)
  "A window of the focused frame showing BUFFER, or nil.  A frame whose focus
Emacs cannot tell (`unknown', some terminals) counts as focused."
  (let ((frame (selected-frame)))
    (and (frame-focus-state frame)
         (get-buffer-window buffer frame))))

(defun emacs-cpp-reverter--ask-soon (idle)
  "Look for a question to ask once Emacs has been idle IDLE seconds.
Already idle: the rest of IDLE from now, as an idle timer would wait for the next
idle period instead."
  (when emacs-cpp-reverter--ask-timer
    (cancel-timer emacs-cpp-reverter--ask-timer))
  (setq emacs-cpp-reverter--ask-timer
        (if-let* ((now (current-idle-time)))
            (run-with-timer (max 0 (- idle (float-time now))) nil
                            #'emacs-cpp-reverter--ask)
          (run-with-idle-timer idle nil #'emacs-cpp-reverter--ask))))

(defun emacs-cpp-reverter--ask ()
  "Ask about each conflicting buffer the focused frame shows, one at a time.
Never while the minibuffer is active (asked again when it closes) or a question
is open."
  (setq emacs-cpp-reverter--ask-timer nil)
  (unless (or emacs-cpp-reverter--asking (active-minibuffer-window))
    (let ((emacs-cpp-reverter--asking t))
      (dolist (buffer (reverse emacs-cpp-reverter--conflicts))
        (when (and (buffer-live-p buffer)
                   (emacs-cpp-reverter--focused-window buffer))
          (setq emacs-cpp-reverter--conflicts (delq buffer emacs-cpp-reverter--conflicts))
          (emacs-cpp-reverter--ask-one buffer))))))

(defun emacs-cpp-reverter--ask-one (buffer)
  "Ask about BUFFER: load the disk version, keep the edits, or diff them."
  (with-current-buffer buffer
    (cond
     ((verify-visited-file-modtime buffer))    ; saved or reverted meanwhile
     ((not (file-readable-p buffer-file-name))) ; deleted: D-152's message
     ((not (buffer-modified-p))                 ; edits undone: an ordinary revert
      (emacs-cpp-reverter--enqueue-revert buffer))
     (t
      (pcase (car (read-multiple-choice
                   (format "%s changed on disk; you have unsaved edits"
                           (buffer-name buffer))
                   '((?l "load disk" "load the file from disk, dropping your edits")
                     (?k "keep yours" "keep your edits; saving asks before overwriting")
                     (?d "diff" "compare buffer and file in ediff to merge"))))
        (?l (revert-buffer t t t)
            (emacs-cpp-reverter--enqueue buffer))
        (?k (setq emacs-cpp-reverter--answered (emacs-cpp-reverter--file-time buffer)))
        (?d (setq emacs-cpp-reverter--answered (emacs-cpp-reverter--file-time buffer))
            ;; Against the file on disk, never the buffer's own recent auto-save,
            ;; which `ediff-current-file' would otherwise offer first (T-275).
            (let ((buffer-auto-save-file-name nil))
              (ediff-current-file))))))))

(defun emacs-cpp-reverter--on-focus ()
  "Ask when a frame regains focus (`after-focus-change-function', D-191)."
  (when (and emacs-cpp-reverter--conflicts (frame-focus-state (selected-frame)))
    (emacs-cpp-reverter--ask-soon 0)))

(defun emacs-cpp-reverter--on-minibuffer-exit ()
  "Ask what waited for the minibuffer to close (D-191)."
  (when emacs-cpp-reverter--conflicts
    (emacs-cpp-reverter--ask-soon emacs-cpp-reverter-ask-idle)))

;; The function held back while reverting is diff-hl's own (D-153; named
;; `diff-hl-update-once' since diff-hl f3408d5, D-225); a diff-hl without it fails
;; here, when it loads, not with marks drawn twice.
(with-eval-after-load 'diff-hl
  (unless (fboundp 'diff-hl-update-once)
    (error "emacs-cpp: diff-hl lacks diff-hl-update-once, which \
lisp/emacs-cpp-reverter.el holds back while reverting; update it (D-153)")))

(add-hook 'find-file-hook #'emacs-cpp-reverter--adopt)
(add-hook 'after-set-visited-file-name-hook #'emacs-cpp-reverter--adopt)
(add-hook 'kill-buffer-hook #'emacs-cpp-reverter--release)
(add-hook 'window-buffer-change-functions #'emacs-cpp-reverter--on-show)
(add-function :after after-focus-change-function #'emacs-cpp-reverter--on-focus)
(add-hook 'minibuffer-exit-hook #'emacs-cpp-reverter--on-minibuffer-exit)

(provide 'emacs-cpp-reverter)
;;; emacs-cpp-reverter.el ends here
