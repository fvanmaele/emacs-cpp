;;; build-clangd-test.el --- the patched clangd's build: one pin, self-contained  -*- lexical-binding: t; -*-

;;; Commentary:

;; packaging/clangd-index-nav (D-207): the PKGBUILD pins the LLVM release for both
;; machines and depends on nothing of pacman's LLVM; build-macos.sh takes the release
;; and the tarball's checksum from the PKGBUILD.  clang-move and clang-change-namespace
;; are built and checked beside clangd (D-283).  These tests read the two files, and
;; run others.sh, build-macos.sh --dry-run and build-arch.sh on stub layouts (T-170,
;; T-220).

;;; Code:

(require 'ert)
(require 'subr-x)
(require 'build-packages)

(defun build-clangd-test--file (name)
  "Return the text of NAME in packaging/clangd-index-nav."
  (with-temp-buffer
    (insert-file-contents (expand-file-name (concat "packaging/clangd-index-nav/" name)
                                            build-packages-root))
    (buffer-string)))

(defun build-clangd-test--assignment (name)
  "Return the PKGBUILD's line or parenthesized block assigning NAME."
  (let ((text (build-clangd-test--file "PKGBUILD")))
    (should (string-match (format "^%s=\\(([^)]*)\\|.*\\)" (regexp-quote name)) text))
    (match-string 1 text)))

(ert-deftest build-clangd-pkgbuild-needs-nothing-of-pacmans-llvm ()
  "D-207: no llvm, llvm-libs or clang among the PKGBUILD's dependencies."
  (dolist (name '("depends" "makedepends"))
    (should-not (string-match-p "llvm\\|clang" (build-clangd-test--assignment name)))))

(ert-deftest build-clangd-pkgbuild-pins-a-release ()
  "D-207: pkgver is a release, three numbers, and names the first source."
  (should (string-match-p "\\`[0-9]+\\.[0-9]+\\.[0-9]+\\'"
                          (build-clangd-test--assignment "pkgver")))
  (should (string-match-p "llvm-project-\\$pkgver\\.src\\.tar\\.xz\""
                          (build-clangd-test--assignment "source"))))

(ert-deftest build-clangd-macos-script-takes-the-pin-from-the-pkgbuild ()
  "D-207: build-macos.sh names no release and no checksum of its own."
  (let ((text (build-clangd-test--file "build-macos.sh")))
    (should (string-match-p "^version=\\$pkgver$" text))
    (should (string-match-p "^tarball_sha256=\\${sha256sums\\[0\\]}$" text))
    (should-not (string-match-p "[0-9]+\\.[0-9]+\\.[0-9]+" text))
    (should-not (string-match-p "[0-9a-f]\\{64\\}" text))))

;; The clang tools built beside clangd (D-283, T-278): the PKGBUILD's `_check_tools'
;; runs the fixes' reproductions on both machines.

(ert-deftest build-clangd-tools-built-checked-and-installed-on-both-machines ()
  "D-283: both build scripts build clang-move and clang-change-namespace, run
`_check_tools' on them and install them beside clangd."
  (let ((pkgbuild (build-clangd-test--file "PKGBUILD"))
        (macos (build-clangd-test--file "build-macos.sh")))
    (dolist (text (list pkgbuild macos))
      (should (string-match-p "--target clangd clangd-indexer clang-resource-headers \\\\
    clang-move clang-change-namespace$" text))
      (should (string-match-p "^  _check_tools build/bin$\\|^_check_tools \"\\$build/bin\" ||"
                              text))
      (dolist (tool '("clang-move" "clang-change-namespace"))
        (should (string-match-p (format "/bin/%s\"$" tool) text))))))

(defun build-clangd-test--check-tools (move namespace)
  "Run the PKGBUILD's `_check_tools' on stand-in tools; return (EXIT . OUTPUT).
MOVE and NAMESPACE are the shell bodies of the stand-in clang-move and
clang-change-namespace."
  (let ((bin (make-temp-file "build-clangd-tools" t)))
    (unwind-protect
        (progn
          (pcase-dolist (`(,name . ,body) `(("clang-move" . ,move)
                                             ("clang-change-namespace" . ,namespace)))
            (let ((file (expand-file-name name bin)))
              (with-temp-file file (insert "#!/bin/sh\n" body "\n"))
              (set-file-modes file #o755)))
          (with-temp-buffer
            (let ((exit (call-process "bash" nil t nil "-c" ". \"$1\"; _check_tools \"$2\""
                                      "bash" (expand-file-name
                                              "packaging/clangd-index-nav/PKGBUILD"
                                              build-packages-root)
                                      bin)))
              (cons exit (buffer-string)))))
      (delete-directory bin t))))

(ert-deftest build-clangd-check-tools-fails-on-each-fix ()
  "D-283: `_check_tools' fails and names the patch when a tool crashes on 0053's
case or clang-move leaves the old header as it was (0055's case)."
  (let ((crash (build-clangd-test--check-tools "exit 0" "exit 139")))
    (should-not (equal (car crash) 0))
    (should (string-match-p "clang-change-namespace failed on two sources (0053)"
                            (cdr crash))))
  (let ((kept (build-clangd-test--check-tools
               "exit 0" "echo 'namespace shapes { } namespace calc { }'")))
    (should-not (equal (car kept) 0))
    (should (string-match-p "anonymous namespace first: exit 0" (cdr kept)))
    (should (string-match-p "more than the include of new.h (0055)" (cdr kept)))))

;; build-macos.sh --dry-run (T-170): what a build removes of other LLVM versions.
;; The script copy runs next to a stub PKGBUILD in a temporary directory; --dry-run
;; stops before the macOS and tool checks, so the test runs on Arch too.

(defun build-clangd-test--dry-run (top cache-tree)
  "Run TOP's build-macos.sh --dry-run; src/build-tests's cache names CACHE-TREE.
Return (EXIT . OUTPUT)."
  (dolist (script '("build-macos.sh" "others.sh"))
    (copy-file (expand-file-name (concat "packaging/clangd-index-nav/" script)
                                 build-packages-root)
               (expand-file-name script top) t))
  (write-region (concat "pkgver=2.0.0\npkgrel=1\n"
                        "source=(\"https://example.invalid/llvm-project-$pkgver.src.tar.xz\")\n"
                        "sha256sums=('00')\n")
                nil (expand-file-name "PKGBUILD" top))
  (dolist (dir '("src/llvm-project-1.0.0.src/llvm" "src/llvm-project-2.0.0.src/llvm"
                 "src/build" "src/build-tests" "src/install"))
    (make-directory (expand-file-name dir top) t))
  (dolist (file '("llvm-project-1.0.0.src.tar.xz" "llvm-project-2.0.0.src.tar.xz"))
    (write-region "" nil (expand-file-name file top)))
  (write-region (format "CMAKE_HOME_DIRECTORY:INTERNAL=%ssrc/%s/llvm\n" top cache-tree)
                nil (expand-file-name "src/build-tests/CMakeCache.txt" top))
  (with-temp-buffer
    (let ((exit (call-process "bash" nil t nil (expand-file-name "build-macos.sh" top)
                              "--dry-run")))
      (cons exit (buffer-string)))))

(ert-deftest build-clangd-macos-dry-run-names-other-versions ()
  "T-170: --dry-run names the other version's tree and tarball, and the test build
configured from that tree; never the pinned version's files; it removes nothing."
  (dolist (case '(("llvm-project-1.0.0.src" t) ("llvm-project-2.0.0.src" nil)))
    (let ((top (file-name-as-directory (make-temp-file "build-clangd-test" t))))
      (unwind-protect
          (let* ((result (build-clangd-test--dry-run top (car case)))
                 (named (sort (mapcar (lambda (line)
                                        (string-remove-prefix "build-macos: would remove "
                                                              line))
                                      (split-string (cdr result) "\n" t))
                              #'string<)))
            (should (equal (car result) 0))
            (should (equal named
                           (sort (append
                                  (list (concat top "llvm-project-1.0.0.src.tar.xz")
                                        (concat top "src/llvm-project-1.0.0.src"))
                                  (and (cadr case) (list (concat top "src/build-tests"))))
                                 #'string<)))
            (dolist (path named)
              (should (string-prefix-p top path))
              (should (file-exists-p path))))
        (delete-directory top t)))))

;; others.sh and build-arch.sh (T-220): `make clangd' on Arch removes what builds of
;; other versions left, after makepkg checked the new sources.  A stub layout under
;; ROOT/packaging/clangd-index-nav, so that the leftovers check runs over it too.

(defconst build-clangd-test--other-versions
  '("llvm-project-1.0.0.src.tar.xz" "llvm-project-1.0.0.src.tar.xz.part"
    "src/llvm-project-1.0.0.src" "src/llvm-project-1.0.0.src.tar.xz" "src/build"
    "clangd-index-nav-1.0.0-4-x86_64.pkg.tar.zst"
    "clangd-index-nav-2.0.0-2-x86_64.pkg.tar.zst")
  "The stub layout's paths of other versions, relative to its package directory.")

(defconst build-clangd-test--pinned
  '("llvm-project-2.0.0.src.tar.xz" "src/llvm-project-2.0.0.src/llvm"
    "src/llvm-project-2.0.0.src.tar.xz" "src/build-tests/CMakeCache.txt"
    "clangd-index-nav-2.0.0-3-x86_64.pkg.tar.zst"
    "clangd-index-nav-debug-2.0.0-3-x86_64.pkg.tar.zst" "0001-a.patch")
  "The stub layout's paths of the pinned version 2.0.0-3, which stay.")

(defun build-clangd-test--versions (root)
  "Write a package directory under ROOT with files of 1.0.0, 2.0.0-2 and 2.0.0-3.
Return the package directory.  The pin is 2.0.0-3; src/build was configured from
1.0.0's tree, src/build-tests from 2.0.0's; a tarball outside it, in ROOT/outside."
  (let ((top (file-name-as-directory
              (expand-file-name "packaging/clangd-index-nav" root))))
    (make-directory (expand-file-name "src/build" top) t)
    (dolist (script '("others.sh" "build-arch.sh"))
      (copy-file (expand-file-name (concat "packaging/clangd-index-nav/" script)
                                   build-packages-root)
                 (expand-file-name script top) t))
    (make-directory (expand-file-name "src/build-tests" top) t)
    (make-directory (expand-file-name "src/llvm-project-1.0.0.src/llvm" top) t)
    (make-directory (expand-file-name "src/llvm-project-2.0.0.src/llvm" top) t)
    (make-directory (expand-file-name "outside" root) t)
    (write-region "pkgver=2.0.0\npkgrel=3\n" nil (expand-file-name "PKGBUILD" top))
    ;; A download of 1.0.0 that failed midway leaves its `.part' (T-244).
    (dolist (file '("llvm-project-1.0.0.src.tar.xz" "llvm-project-2.0.0.src.tar.xz"
                    "llvm-project-1.0.0.src.tar.xz.part"
                    "clangd-index-nav-1.0.0-4-x86_64.pkg.tar.zst"
                    "clangd-index-nav-2.0.0-2-x86_64.pkg.tar.zst"
                    "clangd-index-nav-2.0.0-3-x86_64.pkg.tar.zst"
                    "clangd-index-nav-debug-2.0.0-3-x86_64.pkg.tar.zst" "0001-a.patch"))
      (write-region "" nil (expand-file-name file top)))
    (write-region "" nil (expand-file-name "outside/llvm-project-1.0.0.src.tar.xz" root))
    (dolist (version '("1.0.0" "2.0.0"))
      (make-symbolic-link (format "../llvm-project-%s.src.tar.xz" version)
                          (expand-file-name (format "src/llvm-project-%s.src.tar.xz" version)
                                            top)))
    (pcase-dolist (`(,build . ,version) '(("build" . "1.0.0") ("build-tests" . "2.0.0")))
      (write-region (format "CMAKE_HOME_DIRECTORY:INTERNAL=%ssrc/llvm-project-%s.src/llvm\n"
                            top version)
                    nil (expand-file-name (concat "src/" build "/CMakeCache.txt") top)))
    top))

(defun build-clangd-test--run (program &rest args)
  "Run PROGRAM with ARGS, stdin empty; return (EXIT . OUTPUT)."
  (with-temp-buffer
    (let ((exit (apply #'call-process program nil t nil args)))
      (cons exit (buffer-string)))))

(defun build-clangd-test--exists (top path)
  "Non-nil when PATH under TOP exists, as a file, a directory or a link."
  (or (file-exists-p (expand-file-name path top))
      (file-symlink-p (expand-file-name path top))))

(ert-deftest build-clangd-others-lists-and-removes-other-versions ()
  "T-220: others.sh names every file of another version under its directory and
nothing of the pin or outside it; --remove removes exactly those, after which the
leftovers check passes."
  (let ((root (file-name-as-directory (make-temp-file "build-clangd-test" t))))
    (unwind-protect
        (let* ((top (build-clangd-test--versions root))
               (others (expand-file-name "others.sh" top))
               (default-directory root))
          (let ((listed (build-clangd-test--run "sh" others)))
            (should (equal (car listed) 0))
            (should (equal (sort (split-string (cdr listed) "\n" t) #'string<)
                           (sort (mapcar (lambda (path) (concat top path))
                                         build-clangd-test--other-versions)
                                 #'string<))))
          (let ((check (expand-file-name "scripts/check-leftovers.sh" build-packages-root)))
            (should (equal (car (build-clangd-test--run "sh" check)) 1))
            (let ((removed (build-clangd-test--run "sh" others "--remove")))
              (should (equal (car removed) 0))
              (should (equal (length (split-string (cdr removed) "\n" t))
                             (length build-clangd-test--other-versions))))
            (dolist (path build-clangd-test--other-versions)
              (should-not (build-clangd-test--exists top path)))
            (dolist (path build-clangd-test--pinned)
              (should (build-clangd-test--exists top path)))
            (should (file-exists-p (expand-file-name "outside/llvm-project-1.0.0.src.tar.xz"
                                                     root)))
            (should (equal (build-clangd-test--run "sh" check)
                           '(0 . "leftovers-check: none\n")))
            (should (equal (build-clangd-test--run "sh" others "--remove")
                           '(0 . "none\n")))))
      (delete-directory root t))))

(ert-deftest build-clangd-arch-verifies-before-removing ()
  "T-220: build-arch.sh runs makepkg --verifysource, then removes other versions'
files, then makepkg with its own arguments; a failed check removes nothing.
T-243: the check passes -f, since makepkg's already-built check runs first and
exits 13 when the pin's package archive exists (the stub layout holds it)."
  (dolist (verify-exit '(0 1))
    (let ((root (file-name-as-directory (make-temp-file "build-clangd-test" t))))
      (unwind-protect
          (let* ((top (build-clangd-test--versions root))
                 (bin (expand-file-name "bin" root))
                 (log (expand-file-name "makepkg.log" root))
                 (process-environment
                  (append (list (concat "PATH=" bin path-separator (getenv "PATH"))
                                (concat "STUB_LOG=" log)
                                (format "STUB_VERIFY_EXIT=%d" verify-exit))
                          process-environment)))
            (make-directory bin)
            (write-region "#!/bin/sh
if [ -e src/llvm-project-1.0.0.src ]; then old=yes; else old=no; fi
echo \"$* old=$old\" >> \"$STUB_LOG\"
case $1 in --verifysource)
  case \" $* \" in *\" -f \"*) ;; *)
    [ -e clangd-index-nav-2.0.0-3-x86_64.pkg.tar.zst ] && exit 13 ;; esac
  exit \"$STUB_VERIFY_EXIT\" ;; esac
" nil (expand-file-name "makepkg" bin))
            (set-file-modes (expand-file-name "makepkg" bin) #o755)
            (let ((result (build-clangd-test--run
                           "sh" (expand-file-name "build-arch.sh" top) "-si")))
              (should (equal (car result) verify-exit))
              (should (equal (with-temp-buffer
                               (insert-file-contents log)
                               (buffer-string))
                             (if (eql verify-exit 0)
                                 "--verifysource -f old=yes\n-si old=no\n"
                               "--verifysource -f old=yes\n")))
              (dolist (path build-clangd-test--other-versions)
                (should (eq (and (build-clangd-test--exists top path) t)
                            (eql verify-exit 1))))
              (dolist (path build-clangd-test--pinned)
                (should (build-clangd-test--exists top path)))))
        (delete-directory root t)))))

;; install-macos.sh (D-240, T-219): build-macos.sh's build copied to /opt, swapped in
;; whole.  The tests give an explicit --dest in a temporary directory (no root) and a
;; stand-in build whose clangd is a shell script.

(defun build-clangd-test--fake-build (dir version &rest options)
  "Make a stand-in for build-macos.sh's build in DIR whose clangd says VERSION.
OPTIONS is a plist: :without PREFIX leaves out every file whose path starts with
PREFIX; :no-flags gives a clangd without the patched flags; :extra FILE adds FILE."
  (let ((without (plist-get options :without))
        (flags (if (plist-get options :no-flags)
                   "--other-flag"
                 "--navigation-from-index --header-flags-from-index")))
    (dolist (file (append '("bin/clangd" "bin/clangd-indexer" "bin/clang-move"
                            "bin/clang-change-namespace" "lib/clang/23/include/stddef.h")
                          (and (plist-get options :extra) (list (plist-get options :extra)))))
      (unless (and without (string-prefix-p without file))
        (let ((path (expand-file-name file dir)))
          (make-directory (file-name-directory path) t)
          (with-temp-file path
            (insert (if (string-prefix-p "bin/clangd" file)
                        (format "#!/bin/sh\ncase $1 in\n  --version) echo 'clangd version %s' ;;\n  --help-hidden) echo '%s' ;;\nesac\n"
                                version flags)
                      "/* a stand-in */\n")))
          (when (string-prefix-p "bin/" file)
            (set-file-modes path #o755)))))))

(defun build-clangd-test--install (&rest args)
  "Run install-macos.sh with ARGS, stdin empty; return (EXIT . OUTPUT)."
  (with-temp-buffer
    (let ((exit (apply #'call-process "sh" nil t nil
                       (expand-file-name "packaging/clangd-index-nav/install-macos.sh"
                                         build-packages-root)
                       args)))
      (cons exit (buffer-string)))))

(defun build-clangd-test--version (dir)
  "Return the first line DIR/bin/clangd --version prints."
  (car (process-lines (expand-file-name "bin/clangd" dir) "--version")))

(defmacro build-clangd-test--with-dirs (&rest body)
  "Run BODY with `top' a temporary directory and `dest' TOP/opt/clangd-index-nav."
  (declare (indent 0))
  `(let* ((top (file-name-as-directory (make-temp-file "build-clangd-test" t)))
          (dest (expand-file-name "opt/clangd-index-nav" top)))
     (unwind-protect
         (progn (make-directory (expand-file-name "opt" top))
                ,@body)
       (delete-directory top t))))

(defun build-clangd-test--beside (dest)
  "Return the names in DEST's parent directory."
  (directory-files (file-name-directory dest) nil directory-files-no-dot-files-regexp))

(ert-deftest build-clangd-install-copies-and-replaces-whole ()
  "T-219: a build is copied to --dest; a second one replaces it whole, nothing beside."
  (build-clangd-test--with-dirs
    (let ((one (expand-file-name "one" top))
          (two (expand-file-name "two" top)))
      (build-clangd-test--fake-build one "T1" :extra "bin/only-in-one")
      (build-clangd-test--fake-build two "T2")
      (let ((result (build-clangd-test--install "--from" one "--dest" dest)))
        (should (equal (car result) 0))
        (should (string-match-p "holds clangd version T1" (cdr result))))
      (should (equal (build-clangd-test--version dest) "clangd version T1"))
      (should (file-exists-p (expand-file-name "lib/clang/23/include/stddef.h" dest)))
      (let ((result (build-clangd-test--install "--from" two "--dest" dest)))
        (should (equal (car result) 0)))
      (should (equal (build-clangd-test--version dest) "clangd version T2"))
      (should-not (file-exists-p (expand-file-name "bin/only-in-one" dest)))
      (should (equal (build-clangd-test--beside dest) '("clangd-index-nav"))))))

(ert-deftest build-clangd-install-refuses-an-incomplete-build ()
  "T-219, D-283: a build without a program (clangd, clangd-indexer, clang-move,
clang-change-namespace), the builtin headers or the patched flags stops the script
with the reason and leaves the installed one."
  (build-clangd-test--with-dirs
    (let ((good (expand-file-name "good" top)))
      (build-clangd-test--fake-build good "T1")
      (should (equal (car (build-clangd-test--install "--from" good "--dest" dest)) 0))
      (pcase-dolist (`(,name ,options ,reason)
                     '(("no-indexer" (:without "bin/clangd-indexer") "lacks bin/clangd-indexer")
                       ("no-clangd" (:without "bin/clangd") "lacks bin/clangd")
                       ("no-move" (:without "bin/clang-move") "lacks bin/clang-move")
                       ("no-namespace" (:without "bin/clang-change-namespace")
                        "lacks bin/clang-change-namespace")
                       ("no-headers" (:without "lib/clang") "builtin headers")
                       ("no-flags" (:no-flags t) "lacks --navigation-from-index")))
        (let ((bad (expand-file-name name top)))
          (apply #'build-clangd-test--fake-build bad "T2" options)
          (let ((result (build-clangd-test--install "--from" bad "--dest" dest)))
            (should-not (equal (car result) 0))
            (should (string-match-p (regexp-quote reason) (cdr result))))
          (should (equal (build-clangd-test--version dest) "clangd version T1"))
          (should (equal (build-clangd-test--beside dest) '("clangd-index-nav"))))))))

(ert-deftest build-clangd-install-check-changes-nothing ()
  "T-219: --check names the build, the destination and what is installed there."
  (build-clangd-test--with-dirs
    (let ((build (expand-file-name "build" top)))
      (build-clangd-test--fake-build build "T1")
      (let ((result (build-clangd-test--install "--check" "--from" build "--dest" dest)))
        (should (equal (car result) 0))
        (should (string-match-p (regexp-quote build) (cdr result)))
        (should (string-match-p (regexp-quote dest) (cdr result)))
        (should (string-match-p "clangd version T1" (cdr result)))
        (should (string-match-p "nothing installed" (cdr result))))
      (should-not (file-exists-p dest)))))

(ert-deftest build-clangd-install-default-destination-is-roots ()
  "T-219: without --dest only root installs (make clangd-install runs it with sudo)."
  (skip-unless (/= (user-uid) 0))
  (build-clangd-test--with-dirs
    (let ((build (expand-file-name "build" top)))
      (build-clangd-test--fake-build build "T1")
      (let ((result (build-clangd-test--install "--from" build)))
        (should-not (equal (car result) 0))
        (should (string-match-p "make clangd-install" (cdr result)))))))

(provide 'build-clangd-test)
;;; build-clangd-test.el ends here
