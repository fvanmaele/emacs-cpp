;;; leftovers-test.el --- what builds leave behind: the check and the library index  -*- lexical-binding: t; -*-

;;; Commentary:

;; scripts/check-leftovers.sh (D-222, rule 35) and scripts/build-library-index.sh (D-130,
;; D-133), T-196.  Each script runs from a copy in a temporary directory: the check in a
;; stub tree, the index build with stand-ins for cmake, ninja and clangd-indexer on PATH
;; and a stub library (a git repository with a release tag, a config.h naming its
;; version).  Nothing outside the temporary directory is read or written.

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'subr-x)
(require 'build-packages)

(defun leftovers-test--write (top name &optional text)
  "Write TEXT (default empty) to NAME under TOP, making its directories."
  (let ((file (expand-file-name name top)))
    (make-directory (file-name-directory file) t)
    (write-region (or text "") nil file nil 'silent)))

(defun leftovers-test--run (top program &rest args)
  "Run PROGRAM with ARGS in TOP with sh; return (EXIT . OUTPUT)."
  (with-temp-buffer
    (let* ((default-directory top)
           (exit (apply #'call-process "sh" nil t nil program args)))
      (cons exit (buffer-string)))))

(defun leftovers-test--reported (output)
  "Return the paths OUTPUT's `leftover:' lines name, sorted."
  (sort (cl-loop for line in (split-string output "\n" t)
                 when (string-match "\\`leftover: \\(.*\\) ([0-9]+ KiB)\\'" line)
                 collect (match-string 1 line))
        #'string<))

(ert-deftest leftovers-check-package-archives-and-indexes ()
  "T-196: an archive of another pkgver-pkgrel and a library's other versions,
logs, partial index and kept-aside sources are leftovers; the current ones are not.
T-244: so is a partial download (`.part') of another version's tarball."
  (let ((top (file-name-as-directory (make-temp-file "leftovers-test" t))))
    (unwind-protect
        (progn
          (copy-file (expand-file-name "scripts/check-leftovers.sh" build-packages-root)
                     (expand-file-name "check-leftovers.sh" top))
          (leftovers-test--write top "packaging/p/PKGBUILD" "pkgver=2.0.0\npkgrel=3\n")
          (dolist (name '("packaging/p/p-2.0.0-3-x86_64.pkg.tar.zst"
                          "packaging/p/p-debug-2.0.0-3-x86_64.pkg.tar.zst"
                          "packaging/p/p-2.0.0-2-x86_64.pkg.tar.zst"
                          "packaging/p/p-1.0.0-7-x86_64.pkg.tar.zst"
                          "packaging/p/0001-a.patch"
                          "packaging/p/llvm-project-1.0.0.src.tar.xz.part"
                          "indexes/dealii.dex" "indexes/dealii.dex.part"
                          "indexes/dealii-9.9.1/include/a.h"
                          "indexes/dealii-9.9.1-build/compile_commands.json"
                          "indexes/dealii-9.9.1-build.indexer.log"
                          "indexes/dealii-9.9.0/include/a.h"
                          "indexes/dealii-9.9.0-build.indexer.log"
                          "indexes/.dealii-aside.x1/sources/a.h"
                          "indexes/other-1.0/a.h"))
            (leftovers-test--write top name))
          (leftovers-test--write top "indexes/dealii.stamp"
                                 "(:library dealii :version \"9.9.1\" :sources \"x/\")\n")
          (let ((result (leftovers-test--run top "check-leftovers.sh")))
            (should (equal (car result) 1))
            (should (equal (leftovers-test--reported (cdr result))
                           (sort (list "indexes/.dealii-aside.x1"
                                       "indexes/dealii-9.9.0"
                                       "indexes/dealii-9.9.0-build.indexer.log"
                                       "indexes/dealii.dex.part"
                                       "indexes/other-1.0"
                                       "packaging/p/llvm-project-1.0.0.src.tar.xz.part"
                                       "packaging/p/p-1.0.0-7-x86_64.pkg.tar.zst"
                                       "packaging/p/p-2.0.0-2-x86_64.pkg.tar.zst")
                                 #'string<)))))
      (delete-directory top t))))

(defun leftovers-test--library (top version)
  "Make TOP's stub deal.II at VERSION: a tagged git repository and its config.h."
  (let ((sources (expand-file-name "dealii-src/" top))
        (process-environment (append '("GIT_CONFIG_NOSYSTEM=1" "GIT_AUTHOR_NAME=t"
                                       "GIT_AUTHOR_EMAIL=t@invalid" "GIT_COMMITTER_NAME=t"
                                       "GIT_COMMITTER_EMAIL=t@invalid")
                                     process-environment)))
    (leftovers-test--write sources "include/a.h" (format "// %s\n" version))
    (let ((default-directory sources))
      (unless (file-directory-p (expand-file-name ".git" sources))
        (should (eql 0 (call-process "git" nil nil nil "init" "-q"))))
      (should (eql 0 (call-process "git" nil nil nil "add" "-A")))
      (should (eql 0 (call-process "git" nil nil nil "commit" "-q" "-m" version)))
      (should (eql 0 (call-process "git" nil nil nil "tag" (concat "v" version)))))
    (leftovers-test--write top "include/deal.II/base/config.h"
                           (format "#define DEAL_II_PACKAGE_VERSION \"%s\"\n" version))))

(defun leftovers-test--index (top &optional fails)
  "Run TOP's build-library-index.sh dealii; FAILS names a stand-in that fails:
`cmake' (the configure step) or `indexer'."
  (let ((process-environment
         (append (list (concat "PATH=" (expand-file-name "bin" top) ":"
                               (getenv "PATH"))
                       (concat "INDEXER=" (expand-file-name "bin/indexer" top))
                       (concat "DEALII_SOURCES=" (expand-file-name "dealii-src" top))
                       (concat "DEALII_INCLUDE=" (expand-file-name "include" top))
                       (concat "INDEXER_FAILS=" (if (eq fails 'indexer) "1" ""))
                       (concat "CMAKE_FAILS=" (if (eq fails 'cmake) "1" "")))
                 process-environment)))
    (leftovers-test--run top "scripts/build-library-index.sh" "dealii")))

(ert-deftest leftovers-library-index-kept-until-replaced ()
  "T-196: a failed rebuild keeps the index in use, its sources and its build
directory (generated files the indexed sources include); a new version, once built,
removes the old version's sources, build and logs."
  (let ((top (file-name-as-directory (make-temp-file "leftovers-test" t))))
    (unwind-protect
        (progn
          (make-directory (expand-file-name "scripts" top))
          (copy-file (expand-file-name "scripts/build-library-index.sh" build-packages-root)
                     (expand-file-name "scripts/build-library-index.sh" top) t)
          ;; Stand-ins: cmake makes the build directory and its database, ninja does
          ;; nothing, the indexer writes a RIFF file or fails.
          (leftovers-test--write
           top "bin/cmake"
           "#!/bin/sh\n[ -z \"$CMAKE_FAILS\" ] || exit 4\nwhile [ $# -gt 0 ]; do [ \"$1\" = -B ] && b=$2; shift; done\nmkdir -p \"$b\" && echo '[]' > \"$b/compile_commands.json\"\n")
          (leftovers-test--write top "bin/ninja" "#!/bin/sh\nexit 0\n")
          (leftovers-test--write
           top "bin/indexer"
           "#!/bin/sh\n[ -z \"$INDEXER_FAILS\" ] || exit 3\nprintf 'RIFFindex'\n")
          (dolist (tool '("cmake" "ninja" "indexer"))
            (set-file-modes (expand-file-name (concat "bin/" tool) top) #o755))
          (leftovers-test--library top "9.9.0")
          (let ((first (leftovers-test--index top)))
            (should (equal (car first) 0)))
          (let ((dex (expand-file-name "indexes/dealii.dex" top))
                (header (expand-file-name "indexes/dealii-9.9.0/include/a.h" top))
                (generated (expand-file-name
                            "indexes/dealii-9.9.0-build/compile_commands.json" top)))
            (should (file-exists-p dex))
            (should (file-exists-p header))
            (should (file-exists-p generated))
            ;; A failed rebuild of the same version, at the configure step or at the
            ;; indexer: the index, its sources and its build directory stay.
            (dolist (step '(cmake indexer))
              (let ((failed (leftovers-test--index top step)))
                (should-not (equal (car failed) 0))
                (should (file-exists-p generated))
                (should (file-exists-p header))
                (should (file-exists-p dex))
                (should (string-search "the previous" (cdr failed)))))
            (should-not (file-expand-wildcards (expand-file-name "indexes/.dealii-aside*" top)))
            (should-not (file-exists-p (expand-file-name "indexes/dealii.dex.part" top)))
            ;; A new version: built, then the old version's files go.
            (leftovers-test--library top "9.9.1")
            (let ((second (leftovers-test--index top)))
              (should (equal (car second) 0)))
            (should (file-exists-p (expand-file-name "indexes/dealii-9.9.1/include/a.h" top)))
            (should-not (file-expand-wildcards (expand-file-name "indexes/dealii-9.9.0*" top)))
            (should (string-search ":version \"9.9.1\""
                                   (with-temp-buffer
                                     (insert-file-contents
                                      (expand-file-name "indexes/dealii.stamp" top))
                                     (buffer-string))))))
      (delete-directory top t))))

(provide 'leftovers-test)
;;; leftovers-test.el ends here
