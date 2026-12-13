;; -*- lexical-binding: t; -*-
;; init.el

;; custom-file registration
(setq custom-file (expand-file-name "custom-file.el" user-emacs-directory))

(add-to-list 'load-path
	     (expand-file-name "lisp" user-emacs-directory))

;; Machine-specific paths and settings belong in local.el.  The file is
;; deliberately not tracked; see local.el.example.
(load (expand-file-name "local.el" user-emacs-directory) 'noerror 'nomessage)

(when (and (display-graphic-p)
           (member "IBM Plex Mono" (font-family-list)))
  (set-face-attribute 'default nil :font "IBM Plex Mono" :height (if (boundp 'custom-font-size) custom-font-size 160)))

(menu-bar-mode 0)
(scroll-bar-mode 0)
(tool-bar-mode 0)
(add-to-list 'default-frame-alist '(undecorated . t))

(show-paren-mode 1)
(setq show-paren-delay 0)

(setq display-line-numbers-type 'relative)

(require 'subr-x)

(defconst my/theme-directory
  (expand-file-name "theme" (or (getenv "XDG_CONFIG_HOME") "~/.config")))
(defconst my/theme-state-file (expand-file-name "current" my/theme-directory))

(defun my/current-theme-variant ()
  "Return the desktop theme variant selected by `set-theme`."
  (if (and (file-readable-p my/theme-state-file)
           (string= (string-trim
                     (with-temp-buffer
                       (insert-file-contents my/theme-state-file)
                       (buffer-string)))
                    "light"))
      'light
    'dark))

(defun my/apply-system-theme ()
  "Apply the Modus theme matching the current desktop variant."
  (let ((theme (if (eq (my/current-theme-variant) 'light)
                   'modus-operandi
                 'modus-vivendi)))
    (unless (memq theme custom-enabled-themes)
      (mapc #'disable-theme custom-enabled-themes)
      (load-theme theme t)
      (when (fboundp 'my/refresh-org-latex-previews)
        (my/refresh-org-latex-previews)))))

(my/apply-system-theme)

;; Watch the state directory rather than the file itself because `set-theme`
;; replaces the state file atomically.
(require 'filenotify)
(defvar my/theme-file-watch
  (when (file-directory-p my/theme-directory)
    (file-notify-add-watch
     my/theme-directory '(change attribute-change)
     (lambda (_event)
       (run-with-idle-timer 0.1 nil #'my/apply-system-theme)))))

(which-key-mode 1)

;; Editing

(electric-indent-mode -1)
(setq-default sentence-end-double-space nil)
(setq-local buffer-save-without-query t)
(setq compilation-ask-about-save nil)
 
(defun my-newline-relative ()
  "Insert a newline and align it with the previous nonblank line"
  (interactive "*")
  (newline)
  (indent-relative-first-indent-point))

;; (define-minor-mode my-relative-indent-mode
;;   "use relative indentation for Return and Tab"
;;   :keymap (define-keymap
;; 	    "RET"      #'my-newline-relative
;; 	    "<return>" #'my-newline-relative
;; 	    "TAB"      #'indent-relative
;; 	    "<tab>"    #'indent-relative))
;; (define-globalized-minor-mode my-global-relative-indent-mode
;;   my-relative-indent-mode
;;   (lambda ()
;;     (when (and buffer-file-name (not buffer-read-only))
;;       (my-relative-indent-mode 1))))
;; (my-global-relative-indent-mode 1)

(editorconfig-mode 1)

(add-hook 'prog-mode-hook
          (lambda ()
            (setq-local truncate-lines t)))
(add-hook 'text-mode-hook
	  (lambda ()
	    (setq-local truncate-lines nil)))
(add-hook 'prog-mode-hook #'display-line-numbers-mode)
(column-number-mode 1)

(with-eval-after-load 'compile
  (add-to-list
   'compilation-error-regexp-alist-alist
   '(rustc
     "^[[:space:]]*\\(?:-->\\|:::\\)[[:space:]]+\\(.+\\):\\([0-9]+\\):\\([0-9]+\\)"
     1 2 3))
  (add-to-list 'compilation-error-regexp-alist 'rustc)
  ;; ASan/LSan/UBSan stack frames end in file:line[:column], without the
  ;; trailing colon that ordinary compiler diagnostics use.
  (add-to-list
   'compilation-error-regexp-alist-alist
   '(c-sanitizer
     "^[ \t]*#[0-9]+[ \t]+.*?[ \t]+\\([^ \t\n]+?\\):\\([0-9]+\\)\\(?::\\([0-9]+\\)\\)?[ \t]*$"
     1 2 3))
  (add-to-list 'compilation-error-regexp-alist 'c-sanitizer))

(defun my/c-make (target)
  "Run a C build or check from the nearest Makefile's directory."
  (interactive
   (list (completing-read "Make target: "
                          '("check-sanitize" "run-sanitize" "check"
                            "build-debug" "build-release" "compile-commands")
                          nil t nil nil "check-sanitize")))
  (let ((default-directory
         (or (locate-dominating-file default-directory "Makefile")
             (user-error "No Makefile found above this buffer's directory"))))
    (compile (concat "make " (shell-quote-argument target)))))

;; history

(savehist-mode 1)
(save-place-mode 1)
(recentf-mode 1)

(setq history-delete-duplicates t
      recentf-max-saved-items 200
      enable-recursive-minibuffers t)

(when (fboundp 'minibuffer-depth-indicate-mode)
  (minibuffer-depth-indicate-mode 1))

;; Packages

(require 'package)
(setq package-archives
      '(("gnu"    . "https://elpa.gnu.org/packages/")
        ("nongnu" . "https://elpa.nongnu.org/nongnu/")
        ("melpa"  . "https://melpa.org/packages/")))
(package-initialize)

(defconst my/package-list
  '((org . "9.8")
    auctex consult corfu denote diff-hl jinx kotlin-mode magit marginalia markdown-mode
    olivetti orderless org-fragtog pdf-tools rescript-mode reverse-im vertico exec-path-from-shell)
  "Packages that must be installed for this configuration.")

(defun my/package-name (package)
  "Return the package name from PACKAGE, which may include a version."
  (if (consp package) (car package) package))

(defun my/package-min-version (package)
  "Return PACKAGE's minimum version as a version list, or nil."
  (when (consp package)
    (version-to-list (cdr package))))

(defun my/package-installed-p (package)
  "Return non-nil when PACKAGE is installed at its requested version."
  (package-installed-p (my/package-name package)
                       (my/package-min-version package)))

(defun my/package-install (package)
  "Install PACKAGE, honoring a minimum version when one is specified."
  (let* ((name (my/package-name package))
         (candidate
          (and (consp package)
               (cadr (assq name package-archive-contents)))))
    (when (and (consp package)
               (or (not candidate)
                   (not (version-list-<=
                         (my/package-min-version package)
                         (package-desc-version candidate)))))
      (error "No archive version of %s satisfies %s"
             name (cdr package)))
    ;; Passing the archive descriptor is required to upgrade a package that
    ;; is bundled with Emacs, such as Org.
    (package-install (or candidate name))))

;; Bootstrap a fresh clone.  Refreshing is intentionally done only when at
;; least one declared package is missing or below its minimum version.
(when (seq-some (lambda (package)
                  (not (my/package-installed-p package)))
                my/package-list)
  (package-refresh-contents)
  (dolist (package my/package-list)
    (unless (my/package-installed-p package)
      (my/package-install package))))

(use-package vertico
  :config
  (vertico-mode 1))
(use-package marginalia
  :config
  (marginalia-mode 1))
(use-package consult)
(use-package orderless
  :custom
  (completion-styles '(orderless basic)))

;; Completion is deliberately manual: `M-/' opens Corfu on demand.
(use-package corfu
  :custom
  (corfu-auto nil)
  :bind
  (("M-/" . completion-at-point))
  :init
  (global-corfu-mode))

(use-package exec-path-from-shell
  :init
  (exec-path-from-shell-initialize))

(use-package diff-hl
  :config
  (global-diff-hl-mode)
  (diff-hl-flydiff-mode 1))

;; Notes and documents

(use-package denote
  :hook (dired-mode . denote-dired-mode)
  :bind
  (("C-c n n" . denote)
   ("C-c n r" . denote-rename-file)
   ("C-c n l" . denote-link)
   ("C-c n b" . denote-backlinks)
   ("C-c n d" . denote-dired)
   ("C-c n g" . denote-grep))
  :custom
  (denote-directory (expand-file-name "~/Documents/docs/"))
  :config
  (denote-rename-buffer-mode 1))

(use-package pdf-tools
  :init
  (pdf-loader-install))

(use-package markdown-mode
  :mode ("README\\.md\\'" . gfm-mode)
  :init (setq markdown-command "multimarkdown"
              markdown-indent-on-enter nil)
  :bind (:map markdown-mode-map
              ("C-c C-e" . markdown-do)))

(defun my/tex-file-available-p (file)
  "Return non-nil when kpsewhich can find the TeX FILE."
  (and (executable-find "kpsewhich")
       (eq 0 (call-process "kpsewhich" nil nil nil file))))

(defun my/org-select-latex-preview-process ()
  "Return the XeLaTeX/SVG Org preview process when it is usable."
  (when (and (seq-every-p
              #'my/tex-file-available-p
              '("article.cls" "color.sty" "amsmath.sty" "fontspec.sty"
                "graphicx.sty" "ulem.sty"))
             (executable-find "xelatex")
             (executable-find "dvisvgm")
             (assq 'xelatex org-preview-latex-process-alist))
    'xelatex))

(defvar my/org-latex-preview-process nil
  "The available process used for Org LaTeX previews.")

(defun my/org-enable-fragtog ()
  "Enable automatic fragment toggling when LaTeX preview is available."
  (when my/org-latex-preview-process
    (org-fragtog-mode 1)))

(defun my/refresh-org-latex-previews ()
  "Recreate visible Org LaTeX previews after a theme change."
  (when my/org-latex-preview-process
    (dolist (buffer (buffer-list))
      (with-current-buffer buffer
        (when (and (derived-mode-p 'org-mode)
                   (org-clear-latex-preview))
          (org-latex-preview '(16)))))))

(use-package org
  :hook ((org-mode . org-indent-mode)
         (org-mode . visual-line-mode)
         (org-mode . my/org-enable-fragtog))
  :custom
  (org-highlight-latex-and-related '(native))
  (org-preview-latex-image-directory
   (expand-file-name "emacs/org-latex/"
                     (or (getenv "XDG_CACHE_HOME") "~/.cache")))
  (org-todo-keywords
   '((sequence "NEXT(n)" "TODO(t)" "WAIT(w@)"
               "|" "DONE(d!)" "CANCELLED(c@)")))
  :config
  (setf (plist-get org-format-latex-options :foreground) 'default
        (plist-get org-format-latex-options :background) "Transparent"
        (plist-get org-format-latex-options :scale) 1.25)
  (setq my/org-latex-preview-process
        (my/org-select-latex-preview-process)
        org-startup-with-latex-preview
        (and my/org-latex-preview-process t))
  (when my/org-latex-preview-process
    (setq org-preview-latex-default-process
          my/org-latex-preview-process)))

(use-package org-fragtog
  :after org
  :commands org-fragtog-mode)

;; `ox-latex' automatically prefers latexmk when it is installed.
(use-package ox-latex
  :ensure nil
  :after org
  :custom
  (org-latex-compiler "xelatex"))

(use-package olivetti
  :hook ((org-mode markdown-mode) . olivetti-mode)
  :custom
  (olivetti-body-width 100))

(defun my/latex-enable-flymake ()
  "Enable ChkTeX diagnostics when the executable is installed."
  (when (executable-find "chktex")
    (flymake-mode 1)))

(use-package auctex
  :defer t
  :mode ("\\.tex\\'" . LaTeX-mode)
  :hook ((LaTeX-mode . turn-on-reftex)
         (LaTeX-mode . my/latex-enable-flymake))
  :custom
  (TeX-auto-save t)
  (TeX-parse-self t)
  (TeX-engine 'xetex)
  (TeX-PDF-mode t)
  (TeX-source-correlate-mode t)
  (TeX-source-correlate-start-server t)
  (TeX-view-program-selection '((output-pdf "PDF Tools")))
  (reftex-plug-into-AUCTeX t)
  :config
  (add-hook 'TeX-after-compilation-finished-functions
            #'TeX-revert-document-buffer))

(defun my/jinx-available-p ()
  "Return non-nil when Jinx's native Enchant module is usable.

Jinx can either load an already compiled module or compile one when a C
compiler, pkg-config, and the Enchant development files are available."
  (and module-file-suffix
       (or (locate-library
            (file-name-with-extension "jinx-mod" module-file-suffix) t)
           (and (seq-some #'executable-find '("gcc" "clang" "cc"))
                (executable-find "pkg-config")
                (let ((status
                       (call-process "pkg-config" nil nil nil
                                     "--exists" "enchant-2")))
                  (and (integerp status) (zerop status)))))))

(defun my/enable-jinx ()
  "Enable Jinx without allowing a native-module error to abort major mode."
  (condition-case err
      (jinx-mode 1)
    (error
     (setq jinx-mode nil)
     (message "Jinx disabled: %s" (error-message-string err)))))

(use-package jinx
  :if (my/jinx-available-p)
  :hook (text-mode . my/enable-jinx)
  :custom
  ;; configure jinx to check both Russian and US English simultaneously
  (jinx-languages "en_US ru_RU")
  :bind (("M-$" . jinx-correct)
         ("C-M-$" . jinx-languages)))


;; ETC

(use-package kdl-ts-mode
  ;; The tagged 0.1 revision uses queries incompatible with current grammars.
  :vc (:url "https://github.com/dataphract/kdl-ts-mode" :rev :newest)
  :mode "\\.kdl\\'")

(use-package rescript-ts-mode
  :mode "\\.resi?\\'"
  :hook (rescript-ts-mode . eglot-ensure))

(use-package svelte-ts-mode
  :vc (:url "https://github.com/leafOfTree/svelte-ts-mode"
       :rev :newest)
  :mode "\\.svelte\\'"
  :hook (svelte-ts-mode . eglot-ensure))

(use-package reverse-im
  :custom
  (reverse-im-input-methods '("russian-computer"))
  :config
  (reverse-im-mode t))

(use-package magit
  :bind ("C-x g" . magit-status))

(setq treesit-language-source-alist
      '((c
         "https://github.com/tree-sitter/tree-sitter-c")
        ;; c-ts-mode also loads the C++ queries.
        (cpp
         "https://github.com/tree-sitter/tree-sitter-cpp")
        (rust
         "https://github.com/tree-sitter/tree-sitter-rust")
        (svelte
         "https://github.com/tree-sitter-grammars/tree-sitter-svelte")
        (javascript
         "https://github.com/tree-sitter/tree-sitter-javascript")
        (jsdoc
         "https://github.com/tree-sitter/tree-sitter-jsdoc")
        (css
         "https://github.com/tree-sitter/tree-sitter-css")
        (typescript
         "https://github.com/tree-sitter/tree-sitter-typescript"
         nil
         "typescript/src")
        (tsx
         "https://github.com/tree-sitter/tree-sitter-typescript"
         nil
         "tsx/src")
	(rescript
	 "https://github.com/rescript-lang/tree-sitter-rescript")
	(go
	 "https://github.com/tree-sitter/tree-sitter-go")
        (gomod
         "https://github.com/camdencheek/tree-sitter-go-mod")
	(kdl
	 "https://github.com/tree-sitter-grammars/tree-sitter-kdl")))

(defun my/install-tree-sitter-grammars (&optional rebuild)
  "Install missing configured grammars for this machine.
With prefix argument REBUILD, rebuild even grammars already available."
  (interactive "P")
  (require 'treesit)
  (unless (treesit-available-p)
    (user-error "This Emacs was built without tree-sitter support"))
  (dolist (entry treesit-language-source-alist)
    (let ((language (car entry)))
      (when (or rebuild (not (treesit-language-available-p language)))
        (treesit-install-language-grammar language)
        (unless (treesit-language-available-p language)
          (error "Grammar %s did not install successfully" language))))))

(add-to-list 'major-mode-remap-alist
             '(c-mode . c-ts-mode))

(defun my/c-indent-style ()
  "Use four-space Linux/K&R style for manual C indentation."
  (c-ts-mode-set-style 'linux)
  (setq-local c-ts-indent-offset 4
              indent-tabs-mode nil
              tab-width 4))

(add-hook 'c-ts-mode-hook #'my/c-indent-style)

(add-to-list 'auto-mode-alist
             '("\\.rs\\'" . rust-ts-mode))

(add-to-list 'auto-mode-alist
             '("\\.ts\\'" . typescript-ts-mode))

(add-to-list 'auto-mode-alist
             '("\\.tsx\\'" . tsx-ts-mode))
(add-to-list 'auto-mode-alist
             '("\\.go\\'" . go-ts-mode))

(dolist (hook '(c-ts-mode-hook
                rust-ts-mode-hook
                typescript-ts-mode-hook
                tsx-ts-mode-hook
		go-ts-mode-hook))
  (add-hook hook #'eglot-ensure))

(with-eval-after-load 'project
  (add-to-list 'project-vc-extra-root-markers ".project"))

;;; Eglot

(setq eglot-send-changes-idle-time 0.5) ; Default is 0.5, set higher (e.g., 1.0) if typing feels sluggish
(setq eglot-events-buffer-size 0)       ; Disables background event logging completely

;; Eldoc is intentionally manual below, so show the most severe diagnostic on
;; each affected line instead of relying only on subtle underlines/tooltips.
(setq flymake-show-diagnostics-at-end-of-line nil)
(defun toogle-line-diagnostics ()
  "Toggle concise Flymake diagnostics at the end of each line."
  (interactive)
  (setq flymake-show-diagnostics-at-end-of-line
	(if flymake-show-diagnostics-at-end-of-line
	    nil
	    'short)))

(setq eldoc-echo-area-use-multiline-p nil) ; Prevents Eldoc from resizing windows while typing
(global-eldoc-mode -1)
(global-set-key (kbd "C-h .") #'eldoc) ;; Bind manual call to C-h .

(with-eval-after-load 'eglot
  ;; Request formatting explicitly with `eglot-format-buffer'.
  (add-to-list 'eglot-ignored-server-capabilities :documentOnTypeFormattingProvider)
  (add-to-list 'eglot-ignored-server-capabilities :willSaveWaitUntil)
  (add-to-list 'eglot-server-programs
               '((svelte-ts-mode :language-id "svelte")
                 . ("svelteserver" "--stdio")))
  (add-to-list 'eglot-server-programs
               '((rescript-ts-mode :language-id "rescript")
                 . ("rescript-language-server" "--stdio")))
  (define-key eglot-mode-map (kbd "C-h t") #'eglot-find-typeDefinition)
  (define-key eglot-mode-map (kbd "C-c a") #'eglot-code-actions)
  (define-key eglot-mode-map (kbd "C-c f") #'eglot-format-buffer)
  (define-key eglot-mode-map (kbd "C-c n") #'flymake-goto-next-error)
  (define-key eglot-mode-map (kbd "C-c p") #'flymake-goto-prev-error)
  (define-key eglot-mode-map (kbd "C-c d") #'flymake-show-buffer-diagnostics))

;;; Custom functions

(defun kill-other-buffers ()
  "Kill all buffers except the current one"
  (interactive)
  (mapc 'kill-buffer
	(delq (current-buffer)
	      (seq-filter 'buffer-file-name (buffer-list)))))

(defun kill-all-buffers ()
  "Kill all buffers except the current one, including meta-one"
  (interactive)
  (mapc 'kill-buffer
	(delq (current-buffer)
	      (buffer-list))))

;;; misc

(global-auto-revert-mode 1)

(setq gdb-many-windows t
      gdb-show-main t)

(setq make-backup-files nil)
(setq auto-save-default nil)
(setq create-lockfiles nil)

(setq global-auto-revert-non-file-buffers t ; Refresh Dired too
      auto-revert-verbose nil)

(load custom-file 'noerror 'nomessage)

(global-set-key (kbd "C-x C-b") #'switch-to-buffer)

(global-set-key (kbd "C-x w h") 'windmove-left)
(global-set-key (kbd "C-x w l") 'windmove-right)
(global-set-key (kbd "C-x w j") 'windmove-down)
(global-set-key (kbd "C-x w k") 'windmove-up)
