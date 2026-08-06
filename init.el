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
      (load-theme theme t))))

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

(setq-default sentence-end-double-space nil)
(setq-local buffer-save-without-query t)
(setq compilation-ask-about-save nil)

(editorconfig-mode 1)

(use-package diff-hl
  :ensure t
  :config
  (global-diff-hl-mode)
  (diff-hl-flydiff-mode 1))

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
  (add-to-list 'compilation-error-regexp-alist 'rustc))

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
  '(consult denote magit marginalia orderless pdf-tools markdown-mode reverse-im vertico olivetti corfu)
  "Packages that must be installed for this configuration.")

;; Bootstrap a fresh clone.  Refreshing is intentionally done only when at
;; least one declared package is missing.
(when (seq-some (lambda (package)
                  (not (package-installed-p package)))
                my/package-list)
  (package-refresh-contents)
  (dolist (package my/package-list)
    (unless (package-installed-p package)
      (package-install package))))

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

;; Auto completion example
(use-package corfu
  :custom
  (corfu-auto nil)
  :bind
  (("M-/" . completion-at-point))
  :init
  (global-corfu-mode))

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
  :init (setq markdown-command "multimarkdown")
  :bind (:map markdown-mode-map
              ("C-c C-e" . markdown-do)))

(setq org-todo-keywords
      '((sequence "NEXT(n)" "TODO(t)" "WAIT(w@)"
		  "|" "DONE(d!)" "CANCELLED(c@)")))

(add-hook 'org-mode-hook 'org-latex-preview-mode)

(use-package jinx
  :ensure t
  :hook (hook-mode . global-jinx-mode)
  :custom
  ;; configure jinx to check both Russian and US English simultaneously
  (jinx-languages "en_US ru_RU")
  :bind (("M-$" . jinx-correct)
         ("C-M-$" . jinx-languages)))


;; ETC

(use-package kdl-ts-mode
  :vc (:url "https://github.com/dataphract/kdl-ts-mode")
  :mode "\\.kdl\\'")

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
        (rust
         "https://github.com/tree-sitter/tree-sitter-rust")
        (typescript
         "https://github.com/tree-sitter/tree-sitter-typescript"
         nil
         "typescript/src")
        (tsx
         "https://github.com/tree-sitter/tree-sitter-typescript"
         nil
         "tsx/src")
	(kdl
	 "https://github.com/tree-sitter-grammars/tree-sitter-kdl")))

(add-to-list 'major-mode-remap-alist
             '(c-mode . c-ts-mode))

(add-to-list 'auto-mode-alist
             '("\\.rs\\'" . rust-ts-mode))

(add-to-list 'auto-mode-alist
             '("\\.ts\\'" . typescript-ts-mode))

(add-to-list 'auto-mode-alist
             '("\\.tsx\\'" . tsx-ts-mode))

(dolist (hook '(c-ts-mode-hook
                rust-ts-mode-hook
                typescript-ts-mode-hook
                tsx-ts-mode-hook))
  (add-hook hook #'eglot-ensure))

;;; Eglot

(setq eglot-send-changes-idle-time 0.5) ; Default is 0.5, set higher (e.g., 1.0) if typing feels sluggish
(setq eglot-events-buffer-size 0)       ; Disables background event logging completely

;; Eldoc is intentionally manual below, so show the most severe diagnostic on
;; each affected line instead of relying only on subtle underlines/tooltips.
(setq flymake-show-diagnostics-at-end-of-line 'short)

(setq eldoc-echo-area-use-multiline-p nil) ; Prevents Eldoc from resizing windows while typing
(global-eldoc-mode -1)
(global-set-key (kbd "C-h .") #'eldoc) ;; Bind manual call to C-h .

(with-eval-after-load 'eglot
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

(setq make-backup-files nil)
(setq auto-save-default nil)
(setq create-lockfiles nil)

(setq global-auto-revert-non-file-buffers t ; Refresh Dired too
      auto-revert-verbose nil)

(load custom-file 'noerror 'nomessage)
