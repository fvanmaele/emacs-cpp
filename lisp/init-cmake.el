;;; init-cmake.el --- CMake files  -*- lexical-binding: t; -*-

;;; Commentary:

;; CMakeLists.txt and *.cmake use `cmake-mode' from the system cmake package
;; (D-013), which matches the installed CMake version: Arch's cmake package, or
;; MacPorts' cmake port on macOS (D-050, D-053).  An Emacs from the same package
;; manager may have the directory on `load-path' already; it is named here so that
;; any start, also -Q (the tests), gets the same.  Building is projectile's, on the
;; active preset (D-035).

;;; Code:

(require 'emacs-cpp-checks)

;; Fail loudly (DESIGN 4): without it CMake files open in fundamental-mode.
(emacs-cpp-check-or-error 'cmake-mode system-type)

(defconst emacs-cpp-cmake-mode-directory
  (emacs-cpp-checks-cmake-mode-directory system-type)
  "Where the system cmake package installs cmake-mode.el (D-013, D-053).")

(use-package cmake-mode
  :load-path emacs-cpp-cmake-mode-directory
  :mode ("CMakeLists\\.txt\\'" "\\.cmake\\'"))

(provide 'init-cmake)
;;; init-cmake.el ends here
