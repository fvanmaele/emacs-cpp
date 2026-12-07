;;; build-clangd-test.el --- the patched clangd's build: one pin, self-contained  -*- lexical-binding: t; -*-

;;; Commentary:

;; packaging/clangd-index-nav (D-207): the PKGBUILD pins the LLVM release for both
;; machines and depends on nothing of pacman's LLVM; build-macos.sh takes the release
;; and the tarball's checksum from the PKGBUILD.  These tests read the two files.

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

;; build-macos.sh --dry-run (T-170): what a build removes of other LLVM versions.
;; The script copy runs next to a stub PKGBUILD in a temporary directory; --dry-run
;; stops before the macOS and tool checks, so the test runs on Arch too.

(defun build-clangd-test--dry-run (top cache-tree)
  "Run TOP's build-macos.sh --dry-run; src/build-tests's cache names CACHE-TREE.
Return (EXIT . OUTPUT)."
  (copy-file (expand-file-name "packaging/clangd-index-nav/build-macos.sh"
                               build-packages-root)
             (expand-file-name "build-macos.sh" top) t)
  (write-region (concat "pkgver=2.0.0\n"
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
    (dolist (file (append '("bin/clangd" "bin/clangd-indexer"
                            "lib/clang/23/include/stddef.h")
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
  "T-219: a build without a program, the builtin headers or the patched flags stops
the script with the reason and leaves the installed one."
  (build-clangd-test--with-dirs
    (let ((good (expand-file-name "good" top)))
      (build-clangd-test--fake-build good "T1")
      (should (equal (car (build-clangd-test--install "--from" good "--dest" dest)) 0))
      (pcase-dolist (`(,name ,options ,reason)
                     '(("no-indexer" (:without "bin/clangd-indexer") "lacks bin/clangd-indexer")
                       ("no-clangd" (:without "bin/clangd") "lacks bin/clangd")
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
