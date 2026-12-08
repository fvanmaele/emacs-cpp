;;; emacs-cpp-refactor.el --- C++ refactorings by clang's command-line tools  -*- lexical-binding: t; -*-

;;; Commentary:

;; Refactorings clangd does not offer, by the command-line tools that come with
;; clang (D-094, O-43 (c)): clang-tidy's fixes over the whole project
;; (run-clang-tidy -fix) and moving classes to other files (clang-move).  Each
;; runs on the active preset's compilation database (lisp/emacs-cpp-presets.el) in a
;; compilation buffer from the project root, and afterwards reverts the unmodified
;; buffers whose files it changed.  The tools come from the platform's directory
;; (`emacs-cpp-default-llvm-tools-dir', D-055).
;;
;; Renaming a namespace (D-097) takes clang-change-namespace with a crash fix, built
;; by packaging/clang-change-namespace/build.sh (LLVM 23's own crashes on two
;; sources, D-094).  The tool moves the namespace's code and re-qualifies the
;; references inside it, never the uses outside; those (`old::') are then replaced
;; through an editable list of every line, as MANUAL 8's route by hand.

;;; Code:

(require 'emacs-cpp-presets)
(require 'compile)
(require 'cl-lib)
(require 'grep)
(require 'seq)
(require 'xref)
(require 'emacs-cpp-checks)

(defcustom emacs-cpp-namespace-program
  (expand-file-name "opt/clang-change-namespace/bin/clang-change-namespace"
                    (concat "~" (user-login-name)))
  "Patched clang-change-namespace from packaging/clang-change-namespace (D-097).
`C-c l N' refuses to run when it is missing; LLVM 23's own crashes on two or
more sources (D-094).  The default is under the login's home from the user
database, where build.sh installs it, not under HOME: a walkthrough copy's HOME
or a test's finds the same build (T-263)."
  :type 'file
  :group 'tools)

(defcustom emacs-cpp-move-program
  (expand-file-name "opt/clang-move/bin/clang-move" (concat "~" (user-login-name)))
  "Patched clang-move from packaging/clang-move (D-274, D-280).
`C-c l M' refuses to run when it is missing; LLVM 23's own empties the old header
when every declaration in it moves, even with -old_depend_on_new, so the files
including it stop compiling.  The default is under the login's home, as
`emacs-cpp-namespace-program''s (T-263)."
  :type 'file
  :group 'tools)

(defun emacs-cpp-refactor--tool (name)
  "Return the absolute file name of the clang tool NAME, or signal an error."
  (emacs-cpp-check-or-user-error 'clang-tool name emacs-cpp-default-llvm-tools-dir)
  (emacs-cpp-checks-clang-tool-file name emacs-cpp-default-llvm-tools-dir))

(defun emacs-cpp-refactor--move-program ()
  "Return the patched clang-move, or signal an error when missing (D-280)."
  (emacs-cpp-check-or-user-error 'move emacs-cpp-move-program)
  (expand-file-name emacs-cpp-move-program))

(defun emacs-cpp-refactor--project ()
  "Return (ROOT DATABASE-DIR SOURCES) of the current project's active preset.
SOURCES are the files its compilation database lists."
  (pcase-let* ((`(,root ,_name ,dir) (emacs-cpp-presets--current))
               (build (expand-file-name dir root))
               (database (expand-file-name "compile_commands.json" build)))
    (unless (file-exists-p database)
      (user-error "emacs-cpp: no %s; configure the preset first (C-c p c o)" database))
    (emacs-cpp-presets-check-database database)
    (list root build
          (mapcar (lambda (entry)
                    (expand-file-name (alist-get 'file entry)
                                      (alist-get 'directory entry)))
                  (emacs-cpp-presets--read-json database :object-type 'alist
                                                :array-type 'list)))))

(defun emacs-cpp-refactor--revert (root)
  "Revert the buffers of files under ROOT changed on disk and not modified here.
Under ROOT by true name: a buffer opened through a link to the project is one of
its buffers too (D-277)."
  (let ((true-root (file-name-as-directory (file-truename root))))
    (dolist (buffer (buffer-list))
      (with-current-buffer buffer
        (when (and buffer-file-name
                   (not (buffer-modified-p))
                   (not (verify-visited-file-modtime buffer))
                   (string-prefix-p true-root (file-truename buffer-file-name)))
          (revert-buffer t t t))))))

(defun emacs-cpp-refactor--root-spellings (root sources)
  "Return the spellings of ROOT: as given, its true name, and as SOURCES spell it.
SOURCES are the database's absolute files; a source spells ROOT as the directory
above it whose true name is ROOT's (CMake on macOS writes /tmp for /private/tmp,
D-266).  Each without a final slash, none twice (D-277)."
  (let* ((true-root (directory-file-name (file-truename root)))
         (spellings (delete-dups (list (directory-file-name root) true-root)))
         (seen (make-hash-table :test #'equal)))
    (dolist (source sources)
      (unless (seq-some (lambda (spelling) (string-prefix-p (concat spelling "/") source))
                        spellings)
        (let ((dir (directory-file-name (file-name-directory source)))
              found)
          (while (and dir (not found) (not (gethash dir seen)))
            (puthash dir t seen)
            (if (equal (file-truename dir) true-root)
                (setq found dir)
              (let ((parent (directory-file-name (file-name-directory dir))))
                (setq dir (unless (equal parent dir) parent)))))
          (when found
            (setq spellings (append spellings (list found)))))))
    spellings))

(defun emacs-cpp-refactor--run (root arguments &optional directory note then)
  "Run the shell-quoted ARGUMENTS in a compilation buffer, from DIRECTORY or ROOT.
Modified buffers are saved first, asking as `compile' does; when the tool is
done, the buffers under ROOT it changed are reverted and NOTE, if any, shown.
THEN, if non-nil, is called without arguments after a run that succeeded."
  (save-some-buffers (not compilation-ask-about-save))
  (let* ((default-directory (or directory root))
         (buffer (compilation-start (mapconcat #'shell-quote-argument arguments " "))))
    (with-current-buffer buffer
      (add-hook 'compilation-finish-functions
                (lambda (_buffer status)
                  (emacs-cpp-refactor--revert root)
                  (when note (message "%s" note))
                  (when (and then (string-prefix-p "finished" status))
                    (funcall then)))
                nil t))
    buffer))

(defun emacs-cpp-refactor--include-root (header source)
  "Return the directory HEADER is included from in SOURCE.
clang-move writes the new header's #include as its path relative to the
directory it runs in, so it runs where SOURCE's #include of HEADER starts."
  (let ((spelled
         (with-temp-buffer
           (insert-file-contents source)
           (when (re-search-forward
                  (concat "^[ \t]*#[ \t]*include[ \t]*[\"<]\\([^\">]*"
                          (regexp-quote (file-name-nondirectory header))
                          "\\)[\">]")
                          nil t)
             (match-string 1)))))
    (unless (and spelled (string-suffix-p spelled header))
      (user-error "emacs-cpp: %s does not #include %s; clang-move needs it to"
                  source header))
    (substring header 0 (- (length header) (length spelled)))))

(defun emacs-cpp-refactor-tidy-fix (checks)
  "Apply clang-tidy's fixes for CHECKS to every file of the project (D-094).
An empty CHECKS uses the project's .clang-tidy, as clangd's diagnostics do.  The
fixed lines are formatted by the project's .clang-format (`-format'; its style
defaults to `file'), so inserted braces follow the project's indentation (T-261)."
  (interactive (list (read-string "clang-tidy checks to fix (empty: .clang-tidy): ")))
  (pcase-let ((`(,root ,build ,_sources) (emacs-cpp-refactor--project)))
    (emacs-cpp-refactor--run
     root
     `(,(emacs-cpp-refactor--tool "run-clang-tidy") "-p" ,build "-fix" "-format" "-quiet"
       "-clang-tidy-binary" ,(emacs-cpp-refactor--tool "clang-tidy")
       "-clang-apply-replacements-binary"
       ,(emacs-cpp-refactor--tool "clang-apply-replacements")
       ;; One argument: a value starting with `-' would be read as an option.
       ,@(unless (string-empty-p checks) (list (concat "-checks=" checks)))))))

(defun emacs-cpp-refactor--declarations (tool build old-header old-cc include-root)
  "Return the qualified names clang-move TOOL finds in OLD-HEADER (`-dump_decls').
OLD-CC is a source of BUILD's database that includes it; run from INCLUDE-ROOT.
A failed run is an error that shows the tool's own message."
  (let ((errors (make-temp-file "emacs-cpp-clang-move")))
    (unwind-protect
        (with-temp-buffer
          (let* ((default-directory include-root)
                 (status (call-process tool nil (list t errors) nil
                                       (concat "-old_header=" old-header)
                                       (concat "-old_cc=" old-cc)
                                       "-dump_decls" "-p" build old-cc)))
            (unless (eql status 0)
              (user-error "emacs-cpp: clang-move -dump_decls exited %s on %s: %s" status
                          old-header (with-temp-buffer
                                       (insert-file-contents errors)
                                       (string-trim (buffer-string)))))
            (goto-char (point-min))
            (mapcar (lambda (declaration) (alist-get 'DeclarationName declaration))
                    (json-parse-buffer :object-type 'alist :array-type 'list))))
      (delete-file errors))))

(defun emacs-cpp-refactor--check-move (names declarations old-header old-cc new-header
                                             new-cc)
  "Refuse a move that would move nothing or overwrite a file it moves from (T-265).
NAMES is the comma-separated list asked for, DECLARATIONS what clang-move finds in
OLD-HEADER; the four files are true names."
  (let ((old (list old-header old-cc)))
    (when (or (member new-header old) (member new-cc old) (equal new-header new-cc))
      (user-error "emacs-cpp: the new header and source must be new files, not %s or %s"
                  (file-name-nondirectory old-header) (file-name-nondirectory old-cc))))
  (dolist (name (split-string names "," t "[ \t]+"))
    (unless (member (string-remove-prefix "::" name) declarations)
      (user-error (concat "emacs-cpp: clang-move finds no %s in %s (it wants qualified "
                          "names); there: %s")
                  name (file-name-nondirectory old-header)
                  (if declarations (string-join declarations ", ") "nothing")))))

(defun emacs-cpp-refactor-move (names old-header old-cc new-header new-cc)
  "Move the classes NAMES from OLD-HEADER / OLD-CC to NEW-HEADER / NEW-CC.
NAMES is comma-separated, qualified as needed (\"Foo,ns::Bar\"); the new files
are created when missing (the patched clang-move, D-094, D-280).  The new header
is #included like the old one (relative to the same directory), and the old
header #includes the new one, also when every declaration moves, so the code
using the classes keeps compiling.  The new source must
still be added to the build (CMakeLists.txt); a message says so.  The files go
to clang-move by true name, as it compares them (D-277).  Refused before it runs:
a name clang-move does not find in OLD-HEADER, and a new file that is one of the
old ones (T-265).  The new files are formatted by the project's .clang-format."
  (interactive
   (let* ((names (read-string "Classes to move, qualified (ns::Foo,ns::Bar): "
                              (thing-at-point 'symbol t)))
          (old-header (read-file-name "From header: " nil nil t))
          (old-cc (read-file-name "From source: " nil nil t))
          (new-header (read-file-name "To header: "))
          (new-cc (read-file-name "To source: ")))
     (list names old-header old-cc new-header new-cc)))
  ;; clang-move resolves the directories of the files it parses and compares those
  ;; with its arguments as given: a link in an argument matches nothing (Move.cpp
  ;; 73 - 108), so every path goes by true name, the new ones too.
  (pcase-let* ((`(,root ,build ,_sources) (emacs-cpp-refactor--project))
               (old-header (file-truename (expand-file-name old-header)))
               (old-cc (file-truename (expand-file-name old-cc)))
               (new-header (file-truename (expand-file-name new-header)))
               (new-cc (file-truename (expand-file-name new-cc)))
               (include-root (emacs-cpp-refactor--include-root old-header old-cc))
               (tool (emacs-cpp-refactor--move-program)))
    (emacs-cpp-refactor--check-move
     names (emacs-cpp-refactor--declarations tool build old-header old-cc include-root)
     old-header old-cc new-header new-cc)
    (emacs-cpp-refactor--run
     root
     `(,tool ,(concat "-names=" names)
       ,(concat "-old_header=" old-header) ,(concat "-old_cc=" old-cc)
       ,(concat "-new_header=" (file-relative-name new-header include-root))
       ,(concat "-new_cc=" new-cc)
       ;; The new files in the project's style (clang-move's default is llvm).
       "-old_depend_on_new" "-style=file" "-p" ,build ,old-cc)
     include-root
     (format "Moved %s; add %s to its target in CMakeLists.txt" names
             (file-relative-name new-cc (file-truename root))))))

;;;; Renaming a namespace (D-097)

(defconst emacs-cpp-refactor--namespace-regexp
  "\\`[A-Za-z_][A-Za-z0-9_]*\\(?:::[A-Za-z_][A-Za-z0-9_]*\\)*\\'"
  "A namespace name as the tool takes it: `a' or `a::b', without a leading `::'.")

(defun emacs-cpp-refactor--change-namespace-program ()
  "Return the patched clang-change-namespace, or signal an error when missing."
  (emacs-cpp-check-or-user-error 'change-namespace emacs-cpp-namespace-program)
  (expand-file-name emacs-cpp-namespace-program))

(defun emacs-cpp-refactor--ere-quote (string)
  "Quote STRING for a POSIX extended regular expression (the tool's -file_pattern)."
  (replace-regexp-in-string "[][.*+?^$(){}|\\]" "\\\\\\&" string))

(defun emacs-cpp-refactor--qualified-use (old)
  "Return a regexp matching `OLD::' as a qualifier, its group 1 being `OLD::'.
Not when OLD is the end of a longer name (`xOLD::') or nested in another
namespace (`outer::OLD::'); `::OLD::', the global one, is."
  (concat "\\(?:^\\|[^[:alnum:]_:]\\|\\(?:^\\|[^[:alnum:]_:]\\)::\\)\\("
          (regexp-quote old) "::\\)"))

(defun emacs-cpp-refactor--namespace-uses (root old new)
  "Replace the uses `OLD::' with `NEW::' in ROOT's project files, through a list.
The list is a grep buffer in Emacs 31's grep-edit mode, one line per changed
line, already edited: each edit is in its file's buffer, not saved.  Return the
list buffer, or nil (and a message) when no use is left."
  (let* ((files (project-files (project-current nil root)))
         (use (emacs-cpp-refactor--qualified-use old))
         (default-directory root)
         (case-fold-search nil)
         hits lines)
    ;; xref finds the lines; their text is read from the files, as xref splits a
    ;; line with several matches into pieces.
    (dolist (item (xref-matches-in-files (regexp-quote (concat old "::")) files))
      (let ((location (xref-item-location item)))
        (cl-pushnew (xref-file-location-line location)
                    (alist-get (xref-file-location-file location) hits nil nil #'equal))))
    (pcase-dolist (`(,file . ,numbers) (nreverse hits))
      (with-temp-buffer
        (insert-file-contents file)
        (dolist (line (sort numbers #'<))
          (goto-char (point-min))
          (forward-line (1- line))
          (let ((text (buffer-substring-no-properties (point) (line-end-position))))
            (when (string-match-p use text)
              (push (list (file-relative-name file root) line text
                          (replace-regexp-in-string use (concat new "::") text t t 1))
                    lines))))))
    (if (null lines)
        (progn (message "emacs-cpp: no uses of %s:: left in the project" old) nil)
      (setq lines (nreverse lines))
      (let ((buffer (get-buffer-create (format "*namespace %s -> %s*" old new))))
        (with-current-buffer buffer
          (let ((inhibit-read-only t))
            (erase-buffer)
            (grep-mode)
            (setq default-directory root)
            (insert (format "Uses of %s:: replaced with %s:: (in the files' buffers):\n\n"
                            old new))
            (pcase-dolist (`(,file ,line ,text ,_) lines)
              (insert (format "%s:%d:%s\n" file line text))))
          ;; grep-edit needs the lines parsed as matches, which font-lock does.
          (font-lock-ensure)
          (grep-change-to-grep-edit-mode)
          (goto-char (point-min))
          (forward-line 2)
          (pcase-dolist (`(,file ,line ,_ ,replaced) lines)
            (forward-char (length (format "%s:%d:" file line)))
            (delete-region (point) (line-end-position))
            (insert replaced)
            (forward-line 1))
          (goto-char (point-min)))
        (pop-to-buffer buffer)
        (message "emacs-cpp: %s:: -> %s:: on %d lines of %d files, not saved: check \
the list (C-/ there takes a change back), C-c C-c ends editing, C-x s saves"
                 old new (length lines)
                 (length (delete-dups (mapcar #'car lines))))
        buffer))))

(defconst emacs-cpp-refactor-namespace-sources-file "emacs-cpp-change-namespace.rsp"
  "File in the preset's build directory listing the sources of `C-c l N' (D-253).
The list goes to clang-change-namespace as a response file (`@FILE'): Linux
refuses one argument over 128 KiB, which a database of about 1200 sources
reaches.  Written for each run, removed when the run ends.")

(defun emacs-cpp-refactor--response-file-quote (file)
  "Return FILE quoted for an LLVM response file: in double quotes, `\\' and `\"'
escaped with a backslash, as LLVM's GNU tokenizer reads them."
  (concat "\"" (replace-regexp-in-string "[\\\"]" (lambda (c) (concat "\\" c)) file t t)
          "\""))

(defun emacs-cpp-refactor--write-sources (build sources)
  "Write SOURCES to the response file in BUILD, one quoted file a line; return it."
  (let ((file (expand-file-name emacs-cpp-refactor-namespace-sources-file build))
        (coding-system-for-write 'utf-8-unix))
    (with-temp-file file
      (dolist (source sources)
        (insert (emacs-cpp-refactor--response-file-quote source) "\n")))
    file))

(defun emacs-cpp-refactor-change-namespace (old new)
  "Rename the namespace OLD to NEW in the whole project (D-097).
clang-change-namespace moves the namespace's code in every source of the
active preset's database and the headers they include, and re-qualifies the
references inside it; then the uses outside, `OLD::', become `NEW::' through
an editable list (`emacs-cpp-refactor--namespace-uses')."
  (interactive
   (let ((old (read-string "Namespace to rename (a or a::b): " (thing-at-point 'symbol t))))
     (list old (read-string (format "Rename %s to: " old)))))
  (dolist (name (list old new))
    (unless (string-match-p emacs-cpp-refactor--namespace-regexp name)
      (user-error "emacs-cpp: %S is not a namespace name (a or a::b)" name)))
  (pcase-let* ((program (emacs-cpp-refactor--change-namespace-program))
               (`(,root ,build ,sources) (emacs-cpp-refactor--project))
               ;; The tool matches the pattern against the database's spelling.
               (roots (emacs-cpp-refactor--root-spellings root sources))
               (list (expand-file-name emacs-cpp-refactor-namespace-sources-file build))
               (buffer
                ;; The list is written once an earlier run in the buffer is gone:
                ;; that run's end removes the file of the same name (T-240).
                (let* ((setup compilation-process-setup-function)
                       (compilation-process-setup-function
                        (lambda ()
                          (when setup (funcall setup))
                          (emacs-cpp-refactor--write-sources build sources))))
                  (emacs-cpp-refactor--run
                   root
                   `(,program ,(concat "-old_namespace=" old)
                     ,(concat "-new_namespace=" new)
                     ;; Only the project's files, never a library header with the namespace.
                     ,(concat "-file_pattern=^("
                              (mapconcat #'emacs-cpp-refactor--ere-quote roots "|") ")/")
                     ;; No -style: the tool takes it as its fallback style too, where
                     ;; `file' is refused and the clean-up skipped; it formats its edits
                     ;; in LLVM style.
                     "-i" "-p" ,build ,(concat "@" list))
                   nil nil
                   (lambda () (emacs-cpp-refactor--namespace-uses root old new))))))
    ;; The list goes with the run, whatever its end (D-253).
    (with-current-buffer buffer
      (add-hook 'compilation-finish-functions
                (lambda (_buffer _status)
                  (when (file-exists-p list) (delete-file list)))
                nil t))
    buffer))

(provide 'emacs-cpp-refactor)
;;; emacs-cpp-refactor.el ends here
