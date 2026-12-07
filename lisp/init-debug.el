;;; init-debug.el --- Debugging with dape, gdb and lldb  -*- lexical-binding: t; -*-

;;; Commentary:

;; dape drives gdb through gdb's own DAP mode (D-002).  The `gdb-preset' entry of
;; `dape-configs' debugs an executable of the active CMake preset (D-031):
;;
;;   C-x C-a d gdb-preset RET
;;
;; asks for one of the preset's executable targets (from CMake's file API, so also
;; one never built, D-033), builds it with `cmake --build', and on success starts gdb
;; in the project root.  A failed build
;; starts no session.  gdb never downloads symbols (D-014); it reads every shared
;; library's symbols at start unless `emacs-cpp-debug-lazy-symbols' is set (D-030),
;; and sources `emacs-cpp-debug-gdb-scripts', such as deal.II's printers (D-032).
;; Breakpoints are kept with dape's own `dape-breakpoint-save' and `-load'.
;;
;; `lldb-preset' does the same with lldb-dap (D-051): the debugger on macOS, where
;; Apple silicon has no gdb, and an alternative on Arch.  It takes the same targets
;; and builds them the same way; the gdb options (symbols, scripts) are gdb's only.
;;
;;   C-x C-a d lldb-preset RET
;;
;; In source buffers the fringe (the margin in a terminal) and the line numbers toggle
;; breakpoints with a click, as CLion's gutter does; breakpoints are drawn in the
;; theme's error colour and the line the program stopped at is highlighted (D-036,
;; D-215).

;;; Code:

(require 'emacs-cpp-presets)
(require 'emacs-cpp-checks)
(require 'emacs-cpp-ctest)

;; dape's, bound around its prompt by `emacs-cpp-debug-test'.
(defvar dape-command)

(defcustom emacs-cpp-debug-lazy-symbols nil
  "Non-nil: gdb loads shared-library symbols on demand (D-030).
The first stop is then much faster (RMO: 2.3 s instead of 17 s), but frames in
deal.II have no symbols until gdb's `sharedlibrary' command loads them."
  :type 'boolean
  :group 'tools)

(defcustom emacs-cpp-debug-gdb-scripts nil
  "gdb command scripts sourced at the start of every `gdb-preset' session (D-032).
They are read as gdb command scripts whatever their extension, so deal.II's
contrib/utilities/dotgdbinit.py (gdb commands despite its name) can be listed
directly.  A listed file that does not exist refuses the session."
  :type '(repeat file)
  :group 'tools)

(defcustom emacs-cpp-debug-args nil
  "Arguments of the program `gdb-preset' and `lldb-preset' debug (D-216).
For one project, in its .dir-locals.el, so that each machine picks its own
debugger (gdb on Arch, lldb on the Mac, D-055):
  ((c++-ts-mode . ((emacs-cpp-debug-args . (\"--levels\" \"5\")))))
`:args' typed at `C-x C-a d' replaces them for that session.  A project's
`dape-command' still names one debugger for every machine."
  :type '(repeat string)
  :safe (lambda (value) (and (listp value) (seq-every-p #'stringp value)))
  :group 'tools)

(defcustom emacs-cpp-debug-lldb-dap-program "lldb-dap"
  "The lldb-dap program `lldb-preset' starts (D-051).
A file name with a directory is used as it is; a bare name is looked up on
`exec-path'.  Arch: the lldb package.  macOS: the MacPorts lldb-23 port, linked
as /opt/local/bin/lldb-dap by `sudo port select --set lldb mp-lldb-23', or set
this to its own file, /opt/local/bin/lldb-dap-mp-23.  Set it with
\[customize-variable]; Customize saves it in `custom-file' (D-003)."
  :type '(choice (const :tag "lldb-dap on exec-path" "lldb-dap")
                 (file :tag "Program (path or name)"))
  :group 'tools)

(defcustom emacs-cpp-debug-lldb-debuginfod-timeout 5
  "Seconds lldb waits for one debuginfod request at an `lldb-preset' launch.
D-198.
lldb looks up system libraries' debug info at launch when DEBUGINFOD_URLS is set
(Arch sets it); its own default is debuginfod's 90 s per request, so an
unreachable server held a launch past dape's 60 s.  A launch makes about 6
requests (measured: 2 s each took a launch from 6 to 18 s), so 5 s keeps an
unreachable server under a minute (39 - 40 s); a longer download is skipped."
  :type 'natnum
  :group 'tools)

(defcustom emacs-cpp-debug-default-configuration emacs-cpp-default-debug-configuration
  "The debug configuration `C-x C-a d' offers first in a C++ buffer (D-055).
Offered only while dape's history holds no `gdb-preset' or `lldb-preset' entry;
after that the last one used comes first, as dape does.  The default comes from
the platform's defaults file: `gdb-preset' on Linux, `lldb-preset' on macOS."
  :type '(choice (const gdb-preset) (const lldb-preset))
  :group 'tools)

(defun emacs-cpp-debug--offer-default ()
  "Put `emacs-cpp-debug-default-configuration' first at `C-x C-a d' (D-055).
For `dape-read-config-hook': in a C++ buffer without a project setting
\(`dape-command') and while dape's history has no preset entry, add the
default to the history, where dape's prompt takes its first input from."
  (when (and (derived-mode-p 'c-ts-base-mode)
             (null dape-command)
             (not (seq-some (lambda (entry)
                              (string-match-p "\\`\\(?:gdb\\|lldb\\)-preset\\_>" entry))
                            dape-history)))
    (push (symbol-name emacs-cpp-debug-default-configuration) dape-history)))

(defun emacs-cpp-debug--on-line-number-p (event)
  "Non-nil when EVENT is a click on the line-number column of its window (D-215).
Line numbers are drawn inside the text area, left of the text, so a click there
is a text-area click whose x lies within their width."
  (let ((position (event-start event)))
    (and (null (posn-area position))
         (window-live-p (posn-window position))
         (with-selected-window (posn-window position)
           (and display-line-numbers
                (< (car (posn-x-y position))
                   (line-number-display-width 'pixels)))))))

(defun emacs-cpp-debug-mouse-1 (event)
  "Toggle the breakpoint of the line whose number EVENT clicked (D-215).
Elsewhere in the window, do what `mouse-1' does without this binding."
  (interactive "e")
  (if (emacs-cpp-debug--on-line-number-p event)
      (dape-mouse-breakpoint-toggle event)
    (let* ((position (event-start event))
           (binding (with-current-buffer (window-buffer (posn-window position))
                      (let ((dape-breakpoint-mode nil))
                        (key-binding [mouse-1] t nil position)))))
      (when (commandp binding)
        (call-interactively binding nil (vector event))))))

(defvar emacs-cpp-debug--program-history nil
  "Targets picked for `gdb-preset' and `lldb-preset'.")

(defun emacs-cpp-debug--root ()
  "Return the current project's root, or signal that there is none."
  (let ((project (or (project-current)
                     (user-error "emacs-cpp: %s is in no project; gdb-preset and \
lldb-preset debug a project's CMake preset (D-031, D-051)" default-directory))))
    (expand-file-name (project-root project))))

(defun emacs-cpp-debug--build-dir (root)
  "Return the build directory of the active preset of the project at ROOT."
  (emacs-cpp-presets-binary-dir root (emacs-cpp-presets-active root)))

(defun emacs-cpp-debug-programs (dir)
  "Return the executable targets of build directory DIR as (TARGET . PROGRAM).
Read from CMake's file API reply (D-056), so targets never built are listed
too, for any generator; PROGRAM is the absolute path of the target's file.
Without a reply, the query is written and the session refused: one configure
with `C-c p c o' produces it (`emacs-cpp-presets-targets')."
  (cl-loop for target in (cdr (emacs-cpp-presets-targets dir))
           when (equal (alist-get 'type target) "EXECUTABLE")
           collect (cons (alist-get 'name target)
                         (expand-file-name
                          (alist-get 'path (car (alist-get 'artifacts target)))
                          dir))))

(defun emacs-cpp-debug-read-program ()
  "Ask for an executable target of the active preset; return its program path.
The `:program' of `gdb-preset' and `lldb-preset'; dape calls it in the project
root."
  (let* ((root (emacs-cpp-debug--root))
         (dir (emacs-cpp-debug--build-dir root))
         (programs (emacs-cpp-debug-programs dir))
         (targets (mapcar #'car programs)))
    (unless programs
      (user-error "emacs-cpp: %s has no executable target" dir))
    (cdr (assoc (completing-read
                 (format "Target in %s: " (abbreviate-file-name dir))
                 targets nil t nil 'emacs-cpp-debug--program-history
                 (or (seq-find (lambda (old) (member old targets))
                               emacs-cpp-debug--program-history)
                     (and (length= targets 1) (car targets))))
                programs))))

(defun emacs-cpp-debug-test ()
  "Debug one CTest test of the active preset, picked by name (D-261, DESIGN 8.1).
dape's prompt opens with the machine's preset
\(`emacs-cpp-debug-default-configuration') and the test's program, arguments and
working directory; RET starts it, building the test's target first (D-033)."
  (interactive)
  ;; Loaded before `dape-command' is bound: dape's defcustom inside the binding
  ;; would leave it void once the binding ends.
  (require 'dape)
  (let* ((root (emacs-cpp-debug--root))
         (dir (emacs-cpp-debug--build-dir root))
         (test (emacs-cpp-ctest-read-test (emacs-cpp-ctest-tests dir) "Debug test: "))
         (dape-command (emacs-cpp-ctest-debug-command
                        emacs-cpp-debug-default-configuration test)))
    (call-interactively #'dape)))

(defun emacs-cpp-debug-gdb-arguments ()
  "Return gdb's arguments after `--interpreter=dap', from the options above."
  (dolist (script emacs-cpp-debug-gdb-scripts)
    (unless (file-readable-p script)
      (user-error "emacs-cpp: gdb script %s in emacs-cpp-debug-gdb-scripts does not \
exist (D-032)" script)))
  (append
   '("-iex" "set debuginfod enabled off")
   (when emacs-cpp-debug-gdb-scripts
     ;; "off": every sourced file is read as gdb commands, not by its extension.
     `("-iex" "set script-extension off"
       ,@(mapcan (lambda (script)
                   (list "-iex" (concat "source " (expand-file-name script))))
                 emacs-cpp-debug-gdb-scripts)
       "-iex" "set script-extension soft"))
   (when emacs-cpp-debug-lazy-symbols
     '("-iex" "set auto-solib-add off"))))

(defun emacs-cpp-debug-build-command (root program)
  "Return the command building the target that links PROGRAM in ROOT's preset.
PROGRAM is matched by true name: ctest names it by the path CMake recorded,
which can differ from the build directory's by a link (on macOS CMake records
/tmp for /private/tmp)."
  (let* ((dir (emacs-cpp-debug--build-dir root))
         (true-program (file-truename (expand-file-name program dir)))
         (target (car (seq-find (lambda (entry)
                                  (equal (file-truename (cdr entry)) true-program))
                                (emacs-cpp-debug-programs dir)))))
    (unless target
      (user-error "emacs-cpp: %s is no executable target's program in %s (D-033)"
                  program dir))
    (format "cmake --build %s --target %s" (shell-quote-argument dir)
            (shell-quote-argument target))))

(defun emacs-cpp-debug--local-root (root)
  "Return ROOT as `default-directory' spells it, with a final slash.
That is the directory above `default-directory' whose true name is ROOT's;
ROOT itself when `default-directory' is not under it.  The project's root is
a true name (projectile resolves links), the buffers keep the spelling they
were opened under (D-266)."
  (let ((true-root (file-truename (directory-file-name root)))
        (dir (file-name-as-directory (expand-file-name default-directory)))
        found)
    (while (and dir (not found))
      (if (equal (file-truename (directory-file-name dir)) true-root)
          (setq found dir)
        (let ((parent (file-name-directory (directory-file-name dir))))
          (setq dir (unless (equal parent dir) parent)))))
    (or found (file-name-as-directory root))))

(defun emacs-cpp-debug-path-prefixes (root)
  "Return (LOCAL . REMOTE) when the project at ROOT is spelled two ways, else nil.
LOCAL is ROOT as `default-directory' spells it (`emacs-cpp-debug--local-root'),
REMOTE the source directory of CMake's file API reply, the spelling in the
debug info; both end in a slash.  nil when they are equal strings, or when
they are different directories.  The debuggers match a breakpoint's path as
written (T-230), so dape's prefixes map one onto the other (D-266)."
  (let ((local (emacs-cpp-debug--local-root root))
        (remote (file-name-as-directory
                 (car (emacs-cpp-presets-targets (emacs-cpp-debug--build-dir root))))))
    (when (and (not (equal local remote))
               (equal (file-truename (directory-file-name local))
                      (file-truename (directory-file-name remote))))
      (cons local remote))))

(defun emacs-cpp-debug--prepare-build (config)
  "Return CONFIG with the build of its program (dape's `fn' for `lldb-preset').
dape calls this again after the build, so it sets the command, never appends.
When the project is spelled two ways it also sets dape's `prefix-local' and
`prefix-remote' and says so, unless they are set already (D-266).  It decides
them in the call before the build only: dape's call after it runs in the
compilation buffer, whose directory is the project's true root (T-242)."
  (let ((root (plist-get config 'command-cwd))
        (after-build (plist-member config 'compile)))
    (setq config (plist-put config 'compile
                            (emacs-cpp-debug-build-command root (plist-get config :program))))
    (unless (or after-build
                (plist-member config 'prefix-local) (plist-member config 'prefix-remote))
      (when-let* ((prefixes (emacs-cpp-debug-path-prefixes root)))
        (message "emacs-cpp: breakpoints under %s go to the debugger as %s, the build's \
spelling (D-266)" (car prefixes) (cdr prefixes))
        (setq config (plist-put (plist-put config 'prefix-local (car prefixes))
                                'prefix-remote (cdr prefixes)))))
    config))

(defun emacs-cpp-debug--prepare (config)
  "Return CONFIG with gdb's arguments and the build (dape's `fn' for `gdb-preset')."
  (plist-put (emacs-cpp-debug--prepare-build config) 'command-args
             (append (plist-get (alist-get 'gdb dape-configs) 'command-args)
                     (emacs-cpp-debug-gdb-arguments))))

(defun emacs-cpp-debug-lldb-dap ()
  "Return the lldb-dap program to start, or refuse with the fix (D-051).
The `command' of `lldb-preset'."
  (let ((program emacs-cpp-debug-lldb-dap-program))
    (emacs-cpp-check-or-user-error 'lldb-dap program system-type)
    (emacs-cpp-checks-lldb-dap-file program)))

(defun emacs-cpp-debug--args ()
  "Return `emacs-cpp-debug-args' as dape's `:args', a vector (D-216)."
  (vconcat emacs-cpp-debug-args))

(defun emacs-cpp-debug--gdb (program)
  "Return gdb PROGRAM to start, or refuse naming what asked for `gdb-preset'.
The `command' of `gdb-preset' (D-216): dape's own check says only that the
command is missing; a project's `dape-command' is the usual reason on the Mac."
  (or (executable-find program)
      (user-error "emacs-cpp: %s%s"
                  (emacs-cpp-check-gdb program system-type)
                  (if dape-command
                      (format ".  This project's `dape-command' (%S, from its \
.dir-locals.el) names it; give the project only its arguments in \
`emacs-cpp-debug-args' and each machine picks its debugger (D-216)"
                              dape-command)
                    ""))))

(defun emacs-cpp-debug--preset-config (name prepare)
  "Return dape's configuration NAME with the preset parts and PREPARE as `fn'."
  (let ((config (or (copy-tree (alist-get name dape-configs))
                    (error "emacs-cpp: dape has no `%s' configuration (D-002)" name))))
    (when (plist-get config 'fn)
      (error "emacs-cpp: dape's `%s' configuration has its own `fn'; review \
%s against it (D-031)" name prepare))
    (thread-first
      config
      (plist-put 'fn prepare)
      (plist-put :program #'emacs-cpp-debug-read-program)
      (plist-put :args #'emacs-cpp-debug--args)
      (plist-put :cwd #'dape-cwd))))

(defun emacs-cpp-debug--gdb-preset-config ()
  "Return the `gdb-preset' configuration: dape's `gdb' one plus the preset parts,
started through `emacs-cpp-debug--gdb' (D-216)."
  (let* ((config (emacs-cpp-debug--preset-config 'gdb #'emacs-cpp-debug--prepare))
         (program (plist-get config 'command)))
    (unless (stringp program)
      (error "emacs-cpp: dape's `gdb' configuration has no command name (%S); \
review lisp/init-debug.el (D-216)" program))
    (plist-put config 'command (lambda () (emacs-cpp-debug--gdb program)))))

(defun emacs-cpp-debug--lldb-init-commands ()
  "lldb commands run before the target is made: the debuginfod cap (D-198)."
  (vector (format "settings set plugin.symbol-locator.debuginfod.timeout %d"
                  emacs-cpp-debug-lldb-debuginfod-timeout)))

(defun emacs-cpp-debug--lldb-preset-config ()
  "Return the `lldb-preset' configuration: dape's `lldb-dap' one plus the preset
parts, started with `emacs-cpp-debug-lldb-dap' (D-051), with the debuginfod cap
as its init commands (D-198)."
  (let ((config (emacs-cpp-debug--preset-config 'lldb-dap
                                                #'emacs-cpp-debug--prepare-build)))
    (when (plist-get config :initCommands)
      (error "emacs-cpp: dape's `lldb-dap' configuration has its own initCommands; \
merge them with the debuginfod cap in lisp/init-debug.el (D-198)"))
    (thread-first
      config
      (plist-put 'command #'emacs-cpp-debug-lldb-dap)
      (plist-put :initCommands #'emacs-cpp-debug--lldb-init-commands))))

;; gud (M-x gdb, pdb, perldb) binds its map on `gud-key-prefix' globally when it
;; loads; on the default C-x C-a that would take dape's keys for the session (D-044).
(use-package gud
  :init
  (setq gud-key-prefix (kbd "C-x M-a")))

(use-package dape
  ;; dape binds its prefix only once loaded; this loads it on the first C-x C-a.
  :bind-keymap ("C-x C-a" . dape-global-map)
  ;; Gutter clicks in C and C++ buffers; dape (135 ms) loads with the first one.  Not
  ;; `prog-mode': *scratch* is one, and would load dape at every startup.
  :hook (c-ts-base-mode . dape-breakpoint-mode)
  ;; lldb-dap looks up debug info through debuginfod at launch (Arch sets
  ;; DEBUGINFOD_URLS); a slow server passed the 10 s default and the session failed
  ;; (T-140, D-197).  A slow lookup now only slows the launch; lldb's own cap on an
  ;; unreachable server is `emacs-cpp-debug-lldb-debuginfod-timeout' (D-198).
  :custom (dape-request-timeout 60)
  :config
  (setf (alist-get 'gdb-preset dape-configs) (emacs-cpp-debug--gdb-preset-config))
  (setf (alist-get 'lldb-preset dape-configs) (emacs-cpp-debug--lldb-preset-config))
  (add-hook 'dape-read-config-hook #'emacs-cpp-debug--offer-default)
  ;; One CTest test under the debugger (D-261, DESIGN 8.1); C-t is free in dape's map.
  (keymap-set dape-global-map "C-t" #'emacs-cpp-debug-test)
  ;; A click on a line number toggles its breakpoint too, as in CLion's gutter; the
  ;; fringe left of the numbers is only 8 pixels wide (D-215).
  (keymap-set dape-breakpoint-mode-map "<mouse-1>" #'emacs-cpp-debug-mouse-1)
  ;; The theme styles neither face; inheriting keeps them in the theme's colours.
  (require 'hl-line)
  (face-spec-set 'dape-breakpoint-face '((t :inherit error)))
  (face-spec-set 'dape-source-line-face '((t :inherit hl-line :extend t)))
  ;; dape's debugpy (Python, D-045) listens on 0.0.0.0, every network interface;
  ;; keep the debugger to this machine.  dape connects to `host' (default
  ;; "localhost", which may resolve to IPv6 ::1 first), so name the address too.
  ;; Remote files (TRAMP) are not covered: the adapter then listens on the remote
  ;; machine's loopback, which dape cannot reach (DESIGN 2, one workstation).
  (dolist (name '(debugpy debugpy-module))
    (let* ((config (alist-get name dape-configs))
           (args (plist-get config 'command-args)))
      (unless (and config (or (member "0.0.0.0" args) (member "127.0.0.1" args)))
        (error "emacs-cpp: dape's `%s' configuration changed (command-args %S); \
review its listening address in lisp/init-debug.el (D-045)" name args))
      (plist-put config 'command-args
                 (cl-substitute "127.0.0.1" "0.0.0.0" args :test #'equal))
      (plist-put config 'host "127.0.0.1")))
  ;; dape puts every command on its repeat map; only stepping should repeat (D-037),
  ;; so that after `C-x C-a b' or `w' the next letter is text again.
  (dolist (command '(dape dape-breakpoint-log dape-breakpoint-expression
                     dape-breakpoint-hits dape-breakpoint-function
                     dape-breakpoint-toggle dape-breakpoint-remove-all
                     dape-select-stack dape-select-thread dape-select-session
                     dape-watch-dwim dape-evaluate-expression dape-info))
    (put command 'repeat-map nil)))

(provide 'init-debug)
;;; init-debug.el ends here
