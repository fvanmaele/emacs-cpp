;;; emacs-cpp-checks.el --- emacs-cpp: every check of the machine, in one file  -*- lexical-binding: t; -*-

;;; Commentary:

;; What the configuration needs from the machine, checked in one place (D-260,
;; DESIGN 5.1): programs, grammars, built files, links, the submodules' pins.  A
;; check is a function `emacs-cpp-check-NAME' that returns nil when met, else one
;; message naming what is missing and its fix, without the "emacs-cpp: " prefix.
;; The modules call them where they need the piece, at startup
;; (`emacs-cpp-check-or-error') or on use (`emacs-cpp-check-or-user-error');
;; `make doctor' (scripts/doctor.el) runs every one of `emacs-cpp-checks' at once.
;;
;; Loads no package, only Emacs's own libraries: early-init.el loads it, and the
;; doctor runs before `make packages' too.  Checks of a project's files and the
;; guards that a vendored package still has what a module changes stay in their
;; modules (DESIGN 5.1).

;;; Code:

(require 'seq)
(require 'subr-x)

;; Set by init.el and scripts/doctor.el; the platform's defaults files.
(defvar emacs-cpp-root)
(defvar emacs-cpp-default-exec-path-prepend)
(defvar emacs-cpp-default-xref-search-program)
(defvar emacs-cpp-default-fswatch-program)
(defvar emacs-cpp-default-python-server)
(defvar emacs-cpp-default-python-server-install)
(defvar emacs-cpp-default-llvm-tools-dir)
(defvar emacs-cpp-default-markdown-pdf-install)
(defvar emacs-cpp-default-pdf-open-command)
(defvar pdf-info-epdfinfo-program)
(declare-function pdf-info-check-epdfinfo "pdf-info" (&optional interactive-p))

(defun emacs-cpp-check-or-error (name &rest args)
  "Run the check NAME with ARGS; signal an `error' with its message on a miss.
For startup: a missing piece stops it (DESIGN 4, principle 1)."
  (when-let* ((message (apply (emacs-cpp-checks--function name) args)))
    (error "emacs-cpp: %s" message)))

(defun emacs-cpp-check-or-user-error (name &rest args)
  "Run the check NAME with ARGS; signal a `user-error' with its message on a miss.
For a piece needed on use: the command refuses and names the fix."
  (when-let* ((message (apply (emacs-cpp-checks--function name) args)))
    (user-error "emacs-cpp: %s" message)))

(defun emacs-cpp-checks--function (name)
  "Return the function of the check NAME, a symbol, or signal that none exists."
  (let ((function (intern (format "emacs-cpp-check-%s" name))))
    (unless (fboundp function)
      (error "emacs-cpp: no check named %s" name))
    function))

;;;; Startup: the repository and the platform

(defun emacs-cpp-check-packages (root)
  "Whether `make packages' wrote lib/load-path.el under ROOT (DESIGN 12)."
  (let ((file (expand-file-name "lib/load-path.el" root)))
    (unless (file-exists-p file)
      (format-message "%s is missing; run `make packages' in %s" file root))))

(defconst emacs-cpp-checks-platform-defaults
  '((gnu/linux . defaults-gnu-linux)
    (darwin . defaults-darwin))
  "The defaults file of each platform this configuration serves (D-055).")

(defun emacs-cpp-check-platform (platform)
  "Whether PLATFORM, a `system-type' value, has a defaults file (D-055)."
  (unless (assq platform emacs-cpp-checks-platform-defaults)
    (format "no defaults file for platform %s (D-055)" platform)))

(defun emacs-cpp-checks-prepend-exec-path (dirs)
  "Put DIRS in front of `exec-path' and PATH, keeping their order (D-089).
Emacs finds programs through `exec-path', its subprocesses through PATH; Emacs
started from the Dock gets neither from a shell."
  (dolist (dir (reverse dirs))
    (unless (member dir exec-path)
      (push dir exec-path))
    (unless (member dir (split-string (or (getenv "PATH") "") path-separator))
      (setenv "PATH" (concat dir path-separator (getenv "PATH"))))))

(defun emacs-cpp-check-info-manuals (directory root)
  "Whether `make packages' built the vendored manuals' DIRECTORY/dir (D-039).
ROOT is the repository, named in the fix."
  (unless (file-exists-p (expand-file-name "dir" directory))
    (format-message "no %s/dir; run `make packages' in %s (D-039)" directory root)))

;;;; Startup: Customize's saved values

(defun emacs-cpp-checks-custom-saved (file)
  "Return what FILE, a `custom-file', saves, without loading or applying it.
A plist: :variables, an alist (SYMBOL . VALUE) of `custom-set-variables', each
VALUE evaluated as Customize would; :faces, an alist (FACE . SPEC) of
`custom-set-faces'.  Nil when FILE does not exist."
  (when (file-exists-p file)
    (with-temp-buffer
      (insert-file-contents file)
      (let (variables faces form)
        (while (setq form (condition-case nil
                              (read (current-buffer))
                            (end-of-file nil)))
          (pcase form
            (`(custom-set-variables . ,entries)
             (dolist (entry entries)
               (pcase (eval entry t)
                 (`(,symbol ,value . ,_)
                  (push (cons symbol (eval value t)) variables)))))
            (`(custom-set-faces . ,entries)
             (dolist (entry entries)
               (pcase (eval entry t)
                 (`(,face ,spec . ,_) (push (cons face spec) faces)))))))
        (list :variables (nreverse variables) :faces (nreverse faces))))))

(defconst emacs-cpp-checks-default-face-colour-attributes
  '(:background :foreground :inverse-video)
  "Attributes of a Customize-saved `default' face that hide the theme (D-220).")

(defun emacs-cpp-checks-saved-default-colours (spec)
  "Return the colour attributes SPEC, the saved spec of `default', sets.
In the order of `emacs-cpp-checks-default-face-colour-attributes'; nil when
none."
  (let (found)
    (dolist (entry spec)
      (let ((attributes (cdr-safe entry)))
        ;; (DISPLAY PLIST) as well as (DISPLAY . PLIST).
        (when (and (consp (car-safe attributes)) (null (cdr attributes)))
          (setq attributes (car attributes)))
        (dolist (attribute emacs-cpp-checks-default-face-colour-attributes)
          (when (plist-member attributes attribute)
            (push attribute found)))))
    (seq-filter (lambda (attribute) (memq attribute found))
                emacs-cpp-checks-default-face-colour-attributes)))

(defun emacs-cpp-check-default-face (spec file)
  "Whether SPEC, the `default' face saved with Customize in FILE, sets colours.
A face saved there wins over every theme (D-220); a warning, Emacs still
starts."
  (when-let* ((colours (emacs-cpp-checks-saved-default-colours spec)))
    (format-message
     "The `default' face saved with Customize in %s sets %s.  A face saved there \
wins over every theme, so the text area keeps these colours under any theme.  Fix: \
remove %s from the `default' entry of `custom-set-faces' in that file and keep the \
font attributes (D-220)."
     (abbreviate-file-name file)
     (mapconcat #'symbol-name colours ", ")
     (if (cdr colours) "them" "it"))))

;;;; Startup: programs and grammars

(defun emacs-cpp-check-search-program (program)
  "Whether the executable of PROGRAM is found; textual search runs it (D-081).
PROGRAM is a key of `xref-search-program-alist'."
  (let ((executable (if (eq program 'ripgrep) "rg" (symbol-name program))))
    (unless (executable-find executable)
      (format "%s is not on exec-path; textual search (C-c p ?) runs it (D-081)"
              executable))))

(defun emacs-cpp-check-fd ()
  "Whether fd is on `exec-path': projectile lists projects with it (D-183)."
  (unless (executable-find "fd")
    "fd is not on exec-path; projectile lists projects with it (D-183)"))

(defun emacs-cpp-check-fswatch (program)
  "Whether PROGRAM is the patched fswatch eglot's watches need (D-109, D-127).
The patched build has `--queue-limit' (fswatch patch 0001); it is read from the
binary, 0.1 ms, not from `--help', which would start a process at every
startup."
  (cond
   ((not (and program (file-executable-p program)))
    (format "no fswatch at %s; build packaging/fswatch-no-loss (Arch: cd \
packaging/fswatch-no-loss && makepkg -si; macOS: sh \
packaging/fswatch-no-loss/build-macos.sh), D-127" program))
   ((not (with-temp-buffer
           (set-buffer-multibyte nil)
           (insert-file-contents-literally program)
           (search-forward "queue-limit" nil t)))
    (format "%s is not the patched fswatch (no --queue-limit); build \
packaging/fswatch-no-loss (Arch: cd packaging/fswatch-no-loss && \
makepkg -si; macOS: sh packaging/fswatch-no-loss/build-macos.sh), D-109, D-127" program))))

(defun emacs-cpp-check-cpp-grammar ()
  "Whether the tree-sitter C++ grammar loads: `c++-ts-mode' needs it (D-008)."
  (unless (treesit-language-available-p 'cpp)
    "tree-sitter C++ grammar missing; install tree-sitter-cpp (D-008)"))

(defun emacs-cpp-checks-cmake-mode-directory (platform)
  "Where PLATFORM's cmake package installs cmake-mode.el (D-013, D-053).
Nil for a platform this configuration does not serve."
  (pcase platform
    ('gnu/linux "/usr/share/emacs/site-lisp")
    ('darwin "/opt/local/share/emacs/site-lisp")))

(defun emacs-cpp-check-cmake-mode (platform)
  "Whether PLATFORM's cmake package installed cmake-mode.el (D-013).
Without it CMake files open in `fundamental-mode'."
  (let ((directory (emacs-cpp-checks-cmake-mode-directory platform)))
    (cond
     ((null directory)
      (format "no cmake-mode directory known for %s (D-050)" platform))
     ((not (file-exists-p (expand-file-name "cmake-mode.el" directory)))
      (format "no cmake-mode.el in %s; install %s (D-013)" directory
              (if (eq platform 'darwin) "the cmake port" "the cmake package"))))))

(defun emacs-cpp-check-python-grammar ()
  "Whether the tree-sitter Python grammar loads (D-045)."
  (unless (treesit-language-available-p 'python)
    "tree-sitter Python grammar missing; install tree-sitter-python (D-045)"))

(defun emacs-cpp-check-python-server (program install)
  "Whether the Python language server PROGRAM is on `exec-path' (D-140).
INSTALL is the command that installs it."
  (unless (executable-find program)
    (format-message "the Python language server %s is not on exec-path; install it \
with `%s' (D-140)" program install)))

(defun emacs-cpp-check-svg ()
  "Whether this Emacs draws SVG images, which the tool bar's icons are (D-210)."
  (unless (image-type-available-p 'svg)
    (format-message
     "this Emacs cannot draw SVG images, which the tool bar's icons are (D-210)")))

(defun emacs-cpp-check-toolbar-icons (directory icons)
  "Whether DIRECTORY holds each of ICONS, file names without .svg (D-210)."
  (when-let* ((missing (seq-remove
                        #'file-readable-p
                        (mapcar (lambda (icon)
                                  (expand-file-name (concat icon ".svg") directory))
                                icons))))
    (if (cdr missing)
        (format-message "the tool bar's icons %s are missing (D-210)"
                        (string-join missing ", "))
      (format-message "the tool bar's icon %s is missing (D-210)" (car missing)))))

;;;; On use: the language server, the debugger, the tools

(defconst emacs-cpp-checks-clangd-patched-flags
  '("--navigation-from-index" "--header-flags-from-index")
  "Flags of the patched clangd (D-026, D-028), passed when it is configured.")

(defun emacs-cpp-checks-clangd-missing-flags (program)
  "Return the patched flags PROGRAM's `--help-hidden' does not list.
All of them when it does not run."
  (with-temp-buffer
    (if (eql 0 (call-process program nil t nil "--help-hidden"))
        (seq-remove (lambda (flag)
                      (goto-char (point-min))
                      (search-forward flag nil t))
                    emacs-cpp-checks-clangd-patched-flags)
      emacs-cpp-checks-clangd-patched-flags)))

(defun emacs-cpp-check-clangd-program (program missing-flags)
  "Whether PROGRAM, `emacs-cpp-clangd-program', can start (D-026).
Nil (the system clangd) passes.  MISSING-FLAGS is a function of PROGRAM that
returns the patched flags it lacks."
  (cond
   ((null program) nil)
   ((not (file-executable-p program))
    (format "emacs-cpp-clangd-program %s is not executable; install \
packaging/clangd-index-nav or set it to nil (D-026)" program))
   ((when-let* ((missing (funcall missing-flags program)))
      (format "%s lacks %s; it is not the current patched clangd, rebuild \
packaging/clangd-index-nav (D-026)" program (string-join missing " "))))))

(defun emacs-cpp-check-clangd-patched (program)
  "Whether PROGRAM, `emacs-cpp-clangd-program', is the patched clangd (D-260).
The doctor's check: at use nil starts the system clangd, which lacks navigation
from the index and the header flags (DESIGN 7)."
  (if (null program)
      (format-message "emacs-cpp-clangd-program is nil, so eglot starts the system \
clangd without navigation from its index; build packaging/clangd-index-nav (make \
clangd), install it (Arch: makepkg -si; macOS: make clangd-install) and set it to \
/opt/clangd-index-nav/bin/clangd with `M-x customize-variable' (D-026, D-240)")
    (emacs-cpp-check-clangd-program program #'emacs-cpp-checks-clangd-missing-flags)))

(defun emacs-cpp-checks-lldb-dap-file (program)
  "Return the lldb-dap PROGRAM names: itself when absolute and executable, else
the one on `exec-path'; nil when there is none."
  (if (file-name-absolute-p program)
      (and (file-executable-p program) program)
    (executable-find program)))

(defun emacs-cpp-check-lldb-dap (program platform)
  "Whether lldb-dap PROGRAM, `lldb-preset's adapter, is found on PLATFORM (D-051)."
  (unless (emacs-cpp-checks-lldb-dap-file program)
    (format-message "no lldb-dap at %s; %s, or set \
emacs-cpp-debug-lldb-dap-program (D-051)"
                    program (if (eq platform 'darwin)
                                "install the lldb-23 port and run `sudo port select \
--set lldb mp-lldb-23'"
                              "install the lldb package"))))

(defun emacs-cpp-check-gdb (program platform)
  "Whether gdb PROGRAM, `gdb-preset's adapter, is installed on PLATFORM (D-216)."
  (unless (executable-find program)
    (format "gdb-preset needs %s, which is not installed%s; use lldb-preset (D-051)"
            program (if (eq platform 'darwin) " (Apple silicon has none)" ""))))

(defun emacs-cpp-checks-clang-tool-file (name directory)
  "Return the clang tool NAME: in DIRECTORY when non-nil, else on `exec-path'.
Nil when it is not there or not executable."
  (let ((file (if directory
                  (expand-file-name name directory)
                (executable-find name))))
    (and file (file-executable-p file) file)))

(defun emacs-cpp-check-clang-tool (name directory)
  "Whether the clang tool NAME is found, in DIRECTORY when non-nil (D-094)."
  (unless (emacs-cpp-checks-clang-tool-file name directory)
    (format "%s not found%s; it comes with clang (D-094)" name
            (if directory (format " in %s" directory) " on exec-path"))))

(defun emacs-cpp-check-change-namespace (program)
  "Whether PROGRAM, the patched clang-change-namespace, is executable (D-097)."
  (let ((file (expand-file-name program)))
    (unless (file-executable-p file)
      (format-message "%s not found; it comes with the clangd-index-nav package: \
make clangd, then make clangd-install on the Mac, make clangd MAKEPKG_FLAGS=-si on \
Arch; or set `emacs-cpp-namespace-program' (D-097, D-283)" file))))

(defun emacs-cpp-check-move (program)
  "Whether PROGRAM, the patched clang-move, is executable (D-280)."
  (let ((file (expand-file-name program)))
    (unless (file-executable-p file)
      (format-message "%s not found; it comes with the clangd-index-nav package: \
make clangd, then make clangd-install on the Mac, make clangd MAKEPKG_FLAGS=-si on \
Arch; or set `emacs-cpp-move-program' (D-280, D-283)" file))))

(defun emacs-cpp-check-claude (program)
  "Whether PROGRAM, the agent `C-c l R' runs, is on PATH (D-224).
emacs-cpp-review.el gives the message its own prefix."
  (unless (executable-find program)
    (format-message "`%s' is not on PATH; install Claude Code or set \
`emacs-cpp-review-program' (D-224)" program)))

(defun emacs-cpp-check-pandoc (install)
  "Whether pandoc, which writes the HTML and the PDF, is on `exec-path' (D-184).
INSTALL is the command that installs it."
  (unless (executable-find "pandoc")
    (format "pandoc is not on exec-path; install: %s (D-184, D-204)" install)))

(defun emacs-cpp-check-pdf-engine (engine install)
  "Whether ENGINE, the PDF's LaTeX engine, is on `exec-path' (D-184).
INSTALL is the command that installs it."
  (unless (executable-find engine)
    (format "%s is not on exec-path; install: %s (D-184)" engine install)))

(defun emacs-cpp-check-pdf-opener (opener)
  "Whether OPENER, which opens a PDF outside Emacs, is on `exec-path' (D-202)."
  (unless (executable-find opener)
    (format-message "%s, which opens the PDF outside Emacs, is not on exec-path \
\(`emacs-cpp-default-pdf-open-command', D-202)" opener)))

(defun emacs-cpp-check-epdfinfo (program root)
  "Whether PROGRAM, pdf-tools' server, runs; ROOT is the repository (D-199).
The caller loads pdf-info first."
  (condition-case err
      (let ((pdf-info-epdfinfo-program program))
        (pdf-info-check-epdfinfo)
        nil)
    (error
     (format-message "pdf-tools' server does not run: %s; run `make epdfinfo' in %s \
\(D-199)" (error-message-string err) root))))

;;;; The doctor's own: what nothing else checks (D-260)

(defun emacs-cpp-checks-shadowing-init-files (&optional home emacs-dir)
  "Return the existing files Emacs would load instead of this configuration.
HOME defaults to \"~\", EMACS-DIR to `user-emacs-directory' (D-260).  Emacs
loads \"~/.emacs\" with `load', which takes .elc, then .el, then the bare name,
and \"init\" in ~/.emacs.d the same way, so a stale init.elc wins over the link
to this repository's init.el (`_emacs' is read only on MS-DOS and Windows,
startup.el)."
  (let ((home (or home "~")))
    (seq-filter #'file-exists-p
                (list (expand-file-name ".emacs.elc" home)
                      (expand-file-name ".emacs.el" home)
                      (expand-file-name ".emacs" home)
                      (expand-file-name "init.elc" (or emacs-dir user-emacs-directory))))))

(defun emacs-cpp-checks-shadowing-message (file)
  "Return the message for FILE, an init file loaded in place of this one (D-260)."
  (let ((name (abbreviate-file-name file)))
    (format-message "Emacs loads %s instead of ~/.emacs.d/init.el, so this \
configuration does not run.  Move it aside and restart Emacs: mv %s %s.retired (D-260)"
                    name name name)))

(defun emacs-cpp-check-shadowing-init (&optional home emacs-dir)
  "Whether a file in HOME or EMACS-DIR is loaded in place of init.el (D-260)."
  (when-let* ((files (emacs-cpp-checks-shadowing-init-files home emacs-dir)))
    (mapconcat #'emacs-cpp-checks-shadowing-message files "\n")))

(defun emacs-cpp-check-links (emacs-dir root)
  "Whether init.el and early-init.el in EMACS-DIR lead to ROOT's files (D-003)."
  (let (problems)
    (dolist (name '("init.el" "early-init.el"))
      (let ((link (expand-file-name name emacs-dir))
            (target (expand-file-name name root)))
        (unless (and (file-exists-p link)
                     (equal (file-truename link) (file-truename target)))
          (push (format "%s is not a link to %s; %sln -s %s %s (D-003)"
                        (abbreviate-file-name link) target
                        (cond
                         ((or (file-exists-p link) (file-symlink-p link))
                          (format "move it aside (mv %s %s.retired), then "
                                  (abbreviate-file-name link)
                                  (abbreviate-file-name link)))
                         ((not (file-directory-p emacs-dir))
                          (format "mkdir -p %s, then "
                                  (abbreviate-file-name
                                   (directory-file-name emacs-dir))))
                         (t ""))
                        target (abbreviate-file-name link))
                problems))))
    (when problems
      (string-join (nreverse problems) "\n"))))

(defun emacs-cpp-check-submodules (root &optional paths)
  "Whether every submodule of ROOT, or of PATHS under it, is at its pin (D-116).
`git submodule status' marks a submodule not initialized with `-' (a submodule
added since the last `git submodule update' is an empty directory) and one at
another commit with `+' or `U'."
  (let* ((lines (with-temp-buffer
                  (unless (eql 0 (apply #'call-process "git" nil t nil "-C" root
                                        "submodule" "status" "--" paths))
                    (error "emacs-cpp: git submodule status failed in %s: %s"
                           root (string-trim (buffer-string))))
                  (split-string (buffer-string) "\n" t)))
         missing moved)
    (dolist (line lines)
      (when (string-match "\\`\\([-+U ]\\)[0-9a-f]+ \\([^ ]+\\)" line)
        (pcase (match-string 1 line)
          ("-" (push (match-string 2 line) missing))
          ((or "+" "U") (push (match-string 2 line) moved)))))
    (setq missing (nreverse missing) moved (nreverse moved))
    (when (or missing moved)
      (string-join
       (delq nil
             (list
              (when missing
                (format-message "submodule(s) not checked out:\n  %s\nrun `git \
submodule update --init %s'"
                                (string-join missing "\n  ") (string-join missing " ")))
              (when moved
                (format-message "submodule(s) not at the pinned commit:\n  %s\nrun \
`git submodule update %s', or `git add' them to pin the commit checked out"
                                (string-join moved "\n  ") (string-join moved " ")))))
       "\n"))))

;;;; The list the doctor runs

(defun emacs-cpp-checks-defined-value (file symbol)
  "Return the value FILE, a module, gives SYMBOL, without loading FILE.
Reads its top-level `defcustom', `defconst' or `defvar' of SYMBOL and evaluates
the value form; signals an error when FILE defines no such SYMBOL."
  (with-temp-buffer
    (insert-file-contents file)
    (let (form found)
      (while (and (not found)
                  (setq form (condition-case nil
                                 (read (current-buffer))
                               (end-of-file nil))))
        (pcase form
          (`(,(or 'defcustom 'defconst 'defvar) ,(pred (eq symbol)) ,value . ,_)
           (setq found (list (eval value t))))))
      (unless found
        (error "emacs-cpp: %s defines no %s" file symbol))
      (car found))))

(defvar emacs-cpp-checks--custom nil
  "What `custom-file' saves, as `emacs-cpp-checks-custom-saved' reads it, or nil.
Read once, by `emacs-cpp-checks--custom'.")

(defun emacs-cpp-checks--custom ()
  "Return what `custom-file' saves, read at the first call."
  (or emacs-cpp-checks--custom
      (setq emacs-cpp-checks--custom
            (or (emacs-cpp-checks-custom-saved custom-file)
                (list :variables nil :faces nil)))))

(defun emacs-cpp-checks-setting (symbol module)
  "Return SYMBOL's value as the configuration would have it.
Its current value when bound (inside the configuration); else the value saved in
`custom-file'; else the one MODULE, a file name in lisp/, gives it."
  (let ((saved (assq symbol (plist-get (emacs-cpp-checks--custom) :variables))))
    (cond
     ((boundp symbol) (symbol-value symbol))
     (saved (cdr saved))
     (t (emacs-cpp-checks-defined-value
         (expand-file-name (concat "lisp/" module) emacs-cpp-root) symbol)))))

(defconst emacs-cpp-checks
  `((shadowing-init :when startup :args ,(lambda () nil))
    (links :when doctor
           :args ,(lambda () (list user-emacs-directory emacs-cpp-root)))
    (submodules :when doctor :args ,(lambda () (list emacs-cpp-root)))
    (packages :when startup :args ,(lambda () (list emacs-cpp-root)))
    (platform :when startup :args ,(lambda () (list system-type)))
    (info-manuals :when startup :needs-defaults t
                  :args ,(lambda ()
                           (list (expand-file-name "lib/info" emacs-cpp-root)
                                 emacs-cpp-root)))
    (default-face :when startup :severity warning
                  :args ,(lambda ()
                           (list (cdr (assq 'default (plist-get (emacs-cpp-checks--custom)
                                                                :faces)))
                                 custom-file)))
    (search-program :when startup :needs-defaults t
                    :args ,(lambda () (list emacs-cpp-default-xref-search-program)))
    (fd :when startup :needs-defaults t :args ,(lambda () nil))
    (fswatch :when startup :needs-defaults t
             :args ,(lambda () (list emacs-cpp-default-fswatch-program)))
    (cpp-grammar :when startup :args ,(lambda () nil))
    (cmake-mode :when startup :args ,(lambda () (list system-type)))
    (python-grammar :when startup :args ,(lambda () nil))
    (python-server :when startup :needs-defaults t
                   :args ,(lambda ()
                            (list (car emacs-cpp-default-python-server)
                                  emacs-cpp-default-python-server-install)))
    (svg :when startup :args ,(lambda () nil))
    (toolbar-icons :when use
                   :args ,(lambda ()
                            (list (expand-file-name "icons/lucide" emacs-cpp-root)
                                  (mapcar (lambda (item) (nth 4 item))
                                          (emacs-cpp-checks-setting
                                           'emacs-cpp-toolbar-items "init-toolbar.el")))))
    (clangd-patched :when doctor :needs-defaults t
                    :args ,(lambda ()
                             (list (emacs-cpp-checks-setting
                                    'emacs-cpp-clangd-program "emacs-cpp-presets.el"))))
    (lldb-dap :when use :needs-defaults t :platform darwin
              :args ,(lambda ()
                       (list (emacs-cpp-checks-setting
                              'emacs-cpp-debug-lldb-dap-program "init-debug.el")
                             system-type)))
    (gdb :when use :needs-defaults t :platform gnu/linux
         :args ,(lambda () (list "gdb" system-type)))
    (clang-tool :when use :needs-defaults t
                :each ("run-clang-tidy" "clang-tidy" "clang-apply-replacements")
                :args ,(lambda (name) (list name emacs-cpp-default-llvm-tools-dir)))
    (move :when use :needs-defaults t
          :args ,(lambda ()
                   (list (emacs-cpp-checks-setting
                          'emacs-cpp-move-program "emacs-cpp-refactor.el"))))
    (change-namespace :when use :needs-defaults t
                      :args ,(lambda ()
                               (list (emacs-cpp-checks-setting
                                      'emacs-cpp-namespace-program
                                      "emacs-cpp-refactor.el"))))
    (claude :when use :needs-defaults t
            :args ,(lambda ()
                     (list (emacs-cpp-checks-setting
                            'emacs-cpp-review-program "emacs-cpp-review.el"))))
    (pandoc :when use :needs-defaults t
            :args ,(lambda () (list emacs-cpp-default-markdown-pdf-install)))
    (pdf-engine :when use :needs-defaults t
                :args ,(lambda ()
                         (list (emacs-cpp-checks-setting
                                'emacs-cpp-markdown-pdf-engine "init-writing.el")
                               emacs-cpp-default-markdown-pdf-install)))
    (pdf-opener :when use :needs-defaults t
                :args ,(lambda () (list emacs-cpp-default-pdf-open-command)))
    (epdfinfo :when use :needs pdf-info
              :args ,(lambda ()
                       (list (expand-file-name "lib/pdf-tools/server/epdfinfo"
                                               emacs-cpp-root)
                             emacs-cpp-root))))
  "Every check, in the order `make doctor' runs them (DESIGN 5.1).
Each is (NAME . PLIST), the check `emacs-cpp-check-NAME'.  PLIST: :when, where
the configuration makes it (`startup', `use' or `doctor' only); :severity,
`warning' for a miss the doctor does not count as a failure, as Emacs works
with it (default an error; a shadowing init file is one for the doctor, a
warning at startup, where early-init.el cannot stop it); :args, a
function giving its arguments as the configuration would; :each, a list the
check runs over, each element passed to :args; :needs-defaults, it reads the
platform's defaults file; :needs, a package it needs loaded (the doctor skips it
before `make packages'); :platform, the only platform it is run on (its
debugger).")

(provide 'emacs-cpp-checks)
;;; emacs-cpp-checks.el ends here
