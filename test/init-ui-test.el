;;; init-ui-test.el --- which-key's delays in prompts, the manuals  -*- lexical-binding: t; -*-

;;; Commentary:

;; Tests in the shipped profile (D-080): while a prompt is open, which-key's timer
;; runs at 0.2 s; consult's narrow key `<' in the prompt waits no longer, ESC and
;; any other prefix wait up to 3 s, as outside prompts (D-071).  Closing the last
;; prompt gives the timer its 3 s back, closing an inner one does not.  Batch Emacs
;; reads prompts without a minibuffer, so `minibuffer-depth' is replaced by a stub
;; and the hook functions are called as the minibuffer would call them.
;;
;; The vendored packages' manuals come first (D-039); eglot's is Emacs's own again
;; (D-121), listed once in C-h i.  A `default' face saved with Customize with its own
;; colours is warned about after custom.el loads (D-220), checked with a temporary
;; `custom-file'.

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'init-test)

(defun init-ui-test--timer-delay ()
  "Return the idle delay of which-key's timer in seconds."
  (float-time (timer--time which-key--timer)))

(defun init-ui-test--wait (keys)
  "Return the extra wait `which-key-delay-functions' gives the prefix KEYS."
  (run-hook-with-args-until-success 'which-key-delay-functions keys 1))

(ert-deftest init-ui-which-key-narrow-key-in-prompts ()
  "D-080: `<' in a prompt lists the narrow keys after 0.2 s; other prefixes 3 s."
  (init-test--load)
  (require 'consult)
  (should (equal consult-narrow-key "<"))
  (should (memq #'emacs-cpp-ui--which-key-prompt-opened minibuffer-setup-hook))
  (should (memq #'emacs-cpp-ui--which-key-prompt-closed minibuffer-exit-hook))
  ;; No prompt open: the usual 3 s for every prefix, nothing added.
  (should (= (init-ui-test--timer-delay) 3.0))
  (should-not (init-ui-test--wait "<"))
  (should-not (init-ui-test--wait "ESC"))
  (unwind-protect
      (with-current-buffer (window-buffer (minibuffer-window))
        (should (minibufferp))
        (cl-letf (((symbol-function 'minibuffer-depth) (lambda () 1)))
          (emacs-cpp-ui--which-key-prompt-opened)
          (should (= (init-ui-test--timer-delay) 0.2))
          (should-not (init-ui-test--wait "<"))
          (dolist (keys '("ESC" "C-x" "C-c l"))
            (should (< (abs (- (init-ui-test--wait keys) 2.8)) 1e-9)))
          ;; Another window's buffer while the prompt is open: `<' there is no
          ;; narrow key, so it waits the full 3 s.
          (with-temp-buffer
            (should (< (abs (- (init-ui-test--wait "<") 2.8)) 1e-9))))
        ;; An inner prompt closes: the outer one is still open.
        (cl-letf (((symbol-function 'minibuffer-depth) (lambda () 2)))
          (emacs-cpp-ui--which-key-prompt-closed)
          (should (= (init-ui-test--timer-delay) 0.2)))
        ;; The last prompt closes.
        (cl-letf (((symbol-function 'minibuffer-depth) (lambda () 1)))
          (emacs-cpp-ui--which-key-prompt-closed)
          (should (= (init-ui-test--timer-delay) 3.0))))
    (which-key--start-timer)))

(ert-deftest init-ui-vendored-manuals-first ()
  "D-039, D-121: the vendored packages' manuals come from lib/info; eglot's and
Emacs's own manuals from Emacs; C-h i lists Eglot once."
  (init-test--load)
  (require 'info)
  (let ((lib-info (file-name-as-directory emacs-cpp-info-directory)))
    (should (file-in-directory-p (Info-find-file "magit") lib-info))
    (should-not (file-in-directory-p (Info-find-file "eglot") lib-info))
    (should-not (file-in-directory-p (Info-find-file "emacs") lib-info))
    (with-temp-buffer
      (Info-mode)
      (Info-find-node "dir" "top")
      (goto-char (point-min))
      (should (= 1 (how-many "^\\* Eglot:"))))))

(ert-deftest init-ui-indent-with-spaces ()
  "D-208: Perl indented 12 columns deep gets spaces, no tab."
  (init-test--load)
  (should-not (default-value 'indent-tabs-mode))
  (with-temp-buffer
    (perl-mode)
    (insert "sub f {\nif (1) {\nif (2) {\nprint 1;\n}\n}\n}\n")
    (indent-region (point-min) (point-max))
    (should (string-match-p "^            print 1;$" (buffer-string)))
    (should-not (string-match-p "\t" (buffer-string)))))

(defun init-ui-test--check-with-custom-file (text)
  "Load TEXT as a temporary `custom-file', run the D-220 check, return its warnings.
Each warning is (TYPE MESSAGE LEVEL).  The `default' face's saved specs are put
back and the file removed afterwards."
  (let* ((file (make-temp-file "init-ui-test-custom" nil ".el"
                               (concat ";; -*- lexical-binding: t -*-\n" text)))
         (custom-file file)
         (theme-face (get 'default 'theme-face))
         (saved-face (get 'default 'saved-face))
         warnings)
    (unwind-protect
        (cl-letf (((symbol-function 'display-warning)
                   (lambda (type message &optional level _buffer)
                     (push (list type message level) warnings))))
          (load file nil t)
          (emacs-cpp-ui-check-default-face))
      (put 'default 'theme-face theme-face)
      (put 'default 'saved-face saved-face)
      (custom-theme-recalc-face 'default)
      (delete-file file))
    (nreverse warnings)))

(ert-deftest init-ui-default-face-colours-warned ()
  "D-220: a `default' face saved with its own colours gives one warning naming
`custom-file', the attributes and the fix."
  (init-test--load)
  (let ((warnings (init-ui-test--check-with-custom-file "\
(custom-set-faces
 '(default ((t (:family \"Menlo\" :height 120 :background \"#ffffff\"
               :foreground \"#000000\"))))
 '(region ((t (:background \"yellow\")))))\n")))
    (should (= (length warnings) 1))
    (pcase-let ((`(,type ,message ,level) (car warnings)))
      (should (eq type 'emacs-cpp))
      (should (eq level :warning))
      (should (string-search "init-ui-test-custom" message))
      (should (string-search ":background, :foreground" message))
      (should-not (string-search ":inverse-video" message))
      (should (string-search "remove them" message))
      (should (string-search "keep the font" message))))
  ;; The old (DISPLAY PLIST) form, one attribute.
  (let ((warnings (init-ui-test--check-with-custom-file "\
(custom-set-faces '(default ((t (:inverse-video t)))))\n")))
    (should (= (length warnings) 1))
    (should (string-search ":inverse-video.  " (nth 1 (car warnings))))
    (should (string-search "remove it" (nth 1 (car warnings))))))

(ert-deftest init-ui-default-face-font-only-not-warned ()
  "D-220: a `default' face saved with font attributes only, another face's colours,
or no saved face at all give no warning; init.el checks after loading custom.el."
  (init-test--load)
  (should-not (init-ui-test--check-with-custom-file "\
(custom-set-faces
 '(default ((t (:family \"Menlo\" :height 120))))
 '(region ((t (:background \"yellow\")))))\n"))
  (should-not (init-ui-test--check-with-custom-file ";; nothing saved\n"))
  (with-temp-buffer
    (insert-file-contents (expand-file-name "init.el" build-packages-root))
    (let ((load-at (search-forward "(load custom-file nil t)" nil t)))
      (should load-at)
      (should (search-forward "(emacs-cpp-ui-check-default-face)" nil t)))))

(ert-deftest init-ui-shadowing-init-files ()
  "D-260 (T-227): the files Emacs loads in place of ~/.emacs.d/init.el, in its
order; `_emacs' only counts on MS-DOS and Windows, init.el itself never."
  (init-test--load)
  (let ((home (file-name-as-directory (make-temp-file "emacs-cpp-home" t))))
    (unwind-protect
        (let ((emacs-dir (expand-file-name ".emacs.d/" home)))
          (make-directory emacs-dir)
          (write-region "" nil (expand-file-name "init.el" emacs-dir))
          (write-region "" nil (expand-file-name "_emacs" home))
          (should-not (emacs-cpp-checks-shadowing-init-files home emacs-dir))
          (dolist (name '(".emacs" ".emacs.el" ".emacs.elc"))
            (write-region "" nil (expand-file-name name home)))
          (write-region "" nil (expand-file-name "init.elc" emacs-dir))
          (should (equal (emacs-cpp-checks-shadowing-init-files home emacs-dir)
                         (list (expand-file-name ".emacs.elc" home)
                               (expand-file-name ".emacs.el" home)
                               (expand-file-name ".emacs" home)
                               (expand-file-name "init.elc" emacs-dir)))))
      (delete-directory home t))))

(provide 'init-ui-test)
;;; init-ui-test.el ends here
