;;; init.el --- Teal & Clay Emacs -*- lexical-binding: t; -*-

;; A deliberately small vanilla Emacs: built-in packages where they exist,
;; a handful of completion packages, a generated theme, and no mode-line
;; framework. The palette comes from ~/.local/bin/theme-gen, which renders
;; themes/teal-clay-theme.el from themes/teal-clay.base.el.

;;; Packages ---------------------------------------------------------------

(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(package-initialize)

(require 'use-package)

;;; Files and state --------------------------------------------------------

(let ((var (expand-file-name "var/" user-emacs-directory)))
  (dolist (dir '("backups" "auto-saves"))
    (make-directory (expand-file-name dir var) t))
  (setq backup-directory-alist `(("." . ,(expand-file-name "backups" var)))
        auto-save-file-name-transforms
        `((".*" ,(expand-file-name "auto-saves/" var) t))
        create-lockfiles nil
        custom-file (expand-file-name "custom.el" var)))

(setq recentf-save-file (expand-file-name "var/recentf" user-emacs-directory)
      savehist-file (expand-file-name "var/savehist" user-emacs-directory)
      save-place-file (expand-file-name "var/places" user-emacs-directory))

(load custom-file 'noerror)

;;; Sane defaults ----------------------------------------------------------

(setq-default cursor-type 'bar)
(setq-default indent-tabs-mode nil
              tab-width 4
              fill-column 80)
(setq-default line-spacing 3)

(setq ring-bell-function 'ignore
      use-dialog-box nil
      use-file-dialog nil
      use-short-answers t
      sentence-end-double-space nil
      confirm-kill-processes nil
      mouse-autoselect-window nil
      scroll-margin 4
      scroll-conservatively 101
      help-window-select t
      save-interprogram-paste-before-kill t
      x-stretch-cursor t
      enable-recursive-minibuffers t
      read-process-output-max (* 1024 1024)
      treesit-font-lock-level 4
      display-line-numbers-type 'relative
      frame-title-format '("%b"))

(setq initial-major-mode 'text-mode)
(setq initial-scratch-message nil)

(blink-cursor-mode -1)
(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)
(show-paren-mode 1)
(delete-selection-mode 1)
(electric-pair-mode 1)
(global-auto-revert-mode 1)
(global-hl-line-mode 1)
(recentf-mode 1)
(savehist-mode 1)
(save-place-mode 1)
(winner-mode 1)

(require 'uniquify)
(setq uniquify-buffer-name-style 'forward)

;; Line numbers only in code, and only when a buffer is actually code.
(add-hook 'prog-mode-hook #'display-line-numbers-mode)

;; Keep the mode line to one quiet line: buffer, modified flag, position, VC.
(setq-default mode-line-format
              '("%e"
                mode-line-front-space
                " "
                mode-line-mule-info
                mode-line-client
                mode-line-modified
                mode-line-remote
                mode-line-frame-identification
                mode-line-buffer-identification
                "  "
                mode-line-position
                (vc-mode vc-mode)
                "  "
                mode-line-misc-info
                mode-line-end-spaces))

;; Start a server from a plain GUI launch too; Super+x always connects.
(when (and (not noninteractive) (not (daemonp)))
  (require 'server)
  (unless (server-running-p)
    (server-start)))

;;; Theme and font ---------------------------------------------------------

(add-to-list 'custom-theme-load-path
             (expand-file-name "themes" user-emacs-directory))
(load-theme 'teal-clay t)

;;; Font zoom --------------------------------------------------------------

;; C-= / C-+ grows the font, C-- shrinks it, C-0 resets. Unlike
;; `text-scale-adjust' this applies to every buffer and frame, and keeps the
;; window size fixed, like a browser's zoom.
(defvar tc-font-height 110
  "Default face height in 1/10 pt. 110 means 11 pt.")

(defun tc--font-name ()
  (format "Iosevka Nerd Font Mono-%d" (/ tc-font-height 10)))

(defun tc--apply-font-height ()
  (set-face-attribute 'default nil
                      :family "Iosevka Nerd Font Mono"
                      :height tc-font-height)
  ;; Keep new frames (including daemon clients) at the same size.
  (setq default-frame-alist
        (cons (cons 'font (tc--font-name))
              (assq-delete-all 'font default-frame-alist)))
  (when (seq-some #'display-graphic-p (frame-list))
    (set-frame-font (tc--font-name) t t)))

(defun tc-zoom-in ()
  "Increase the font size by one point."
  (interactive)
  (setq tc-font-height (min 320 (+ tc-font-height 10)))
  (tc--apply-font-height))

(defun tc-zoom-out ()
  "Decrease the font size by one point."
  (interactive)
  (setq tc-font-height (max 60 (- tc-font-height 10)))
  (tc--apply-font-height))

(defun tc-zoom-reset ()
  "Reset the font size to the default 11 pt."
  (interactive)
  (setq tc-font-height 110)
  (tc--apply-font-height))

(tc--apply-font-height)
(when (display-graphic-p)
  (set-frame-parameter nil 'alpha-background 0.90))

;; C-- would otherwise be `negative-argument'; M-- still does that.
(keymap-global-set "C-=" #'tc-zoom-in)
(keymap-global-set "C-+" #'tc-zoom-in)
(keymap-global-set "C--" #'tc-zoom-out)
(keymap-global-set "C-0" #'tc-zoom-reset)

;;; Tree-sitter ------------------------------------------------------------

;; Prefer parser-based modes when the grammar is installed; otherwise the
;; classic mode stays in place. C (and Lua, Markdown, Vim) grammars are
;; already on this machine. Install others with
;; M-x treesit-install-language-grammar, then restart Emacs.
(dolist (entry '((c-mode c-ts-mode c)
                 (c++-mode c++-ts-mode cpp)
                 (cmake-mode cmake-ts-mode cmake)
                 (css-mode css-ts-mode css)
                 (csharp-mode csharp-ts-mode c-sharp)
                 (dockerfile-mode dockerfile-ts-mode dockerfile)
                 (go-mode go-ts-mode go)
                 (html-mode html-ts-mode html)
                 (java-mode java-ts-mode java)
                 (js-mode js-ts-mode javascript)
                 (js-json-mode json-ts-mode json)
                 (json-mode json-ts-mode json)
                 (lua-mode lua-ts-mode lua)
                 (markdown-mode markdown-ts-mode markdown)
                 (php-mode php-ts-mode php)
                 (python-mode python-ts-mode python)
                 (ruby-mode ruby-ts-mode ruby)
                 (rust-mode rust-ts-mode rust)
                 (toml-mode toml-ts-mode toml)
                 (typescript-mode typescript-ts-mode typescript)
                 (yaml-mode yaml-ts-mode yaml)))
  (when (and (fboundp (nth 1 entry))
             (treesit-language-available-p (nth 2 entry)))
    (add-to-list 'major-mode-remap-alist (cons (nth 0 entry) (nth 1 entry)))))

;;; Markdown ---------------------------------------------------------------

;; Emacs 31 ships a tree-sitter Markdown mode plus a read-only
;; `markdown-ts-view-mode' (markup hidden, inline images, native code
;; blocks), but does not associate .md with either. Both grammars are
;; installed here: `markdown' and `markdown-inline'.
(when (require 'markdown-ts-mode nil t)
  (add-to-list 'auto-mode-alist '("\\.md\\'" . markdown-ts-mode))
  (add-to-list 'auto-mode-alist '("\\.markdown\\'" . markdown-ts-mode))

  (defun tc-markdown-view ()
    "Read the current Markdown buffer in `markdown-ts-view-mode'."
    (interactive)
    (unless (derived-mode-p 'markdown-ts-mode 'markdown-ts-view-mode)
      (user-error "Not a Markdown buffer"))
    (markdown-ts-view-mode))

  (defun tc-markdown-edit ()
    "Return from `markdown-ts-view-mode' to editing."
    (interactive)
    (when (derived-mode-p 'markdown-ts-view-mode)
      (read-only-mode -1)
      (dolist (var '(markdown-ts-hide-markup markdown-ts-inline-images
                     markdown-ts-hard-line-break-backslash
                     markdown-ts-hard-line-break-space
                     markdown-ts-enable-code-block-context-mode
                     markdown-ts-enable-table-mode))
        (kill-local-variable var))
      (markdown-ts-mode)))

  (keymap-set markdown-ts-mode-map "C-c C-v v" #'tc-markdown-view)
  ;; `e' to go back to editing, `q' still quits the window.
  (keymap-set markdown-ts-view-mode-map "e" #'tc-markdown-edit)

  ;; Keep Evil's motions in the reader (/ then n still repeats a search),
  ;; but take over the keys that are useless in a read-only buffer.
  (with-eval-after-load 'evil
    (evil-define-key 'normal markdown-ts-view-mode-map
      "e" #'tc-markdown-edit
      "q" #'quit-window
      (kbd "TAB") #'markdown-ts-outline-cycle)))

;;; Completion -------------------------------------------------------------

(use-package vertico
  :ensure t
  :init (vertico-mode 1)
  :custom
  (vertico-count 12)
  (vertico-cycle t)
  (vertico-resize t))

(use-package orderless
  :ensure t
  :config
  (setq completion-styles '(orderless basic)
        completion-category-defaults nil
        completion-category-overrides
        '((file (styles . (basic partial-completion))))))

(use-package marginalia
  :ensure t
  :init (marginalia-mode 1))

(defun tc-search-project ()
  "Search with ripgrep when available, otherwise fall back to grep."
  (interactive)
  (call-interactively (if (executable-find "rg")
                          #'consult-ripgrep
                        #'consult-grep)))

(use-package consult
  :ensure t
  :bind (("C-x b" . consult-buffer)
         ("C-x C-r" . consult-recent-file)
         ("M-s l" . consult-line)
         ("M-y" . consult-yank-pop)
         ("C-c f" . tc-search-project)))

(use-package corfu
  :ensure t
  :init (global-corfu-mode 1)
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.25)
  (corfu-auto-prefix 2)
  (corfu-cycle t)
  (corfu-preselect 'prompt))

(use-package cape
  :ensure t
  :init
  (add-hook 'completion-at-point-functions #'cape-dabbrev)
  (add-hook 'completion-at-point-functions #'cape-file))

;;; Vim editing ------------------------------------------------------------

;; Evil adds modal editing on top of Emacs; it does not remove the Emacs
;; bindings. C-g still cancels anything and M-x still runs any command.
;; SPACE is the leader for what you would otherwise reach for C-x to do.
(setq evil-want-integration t
      evil-want-keybinding nil
      evil-undo-system 'undo-redo
      evil-want-C-u-scroll t
      evil-want-C-d-scroll t
      evil-respect-visual-line-mode t
      evil-split-window-below t
      evil-vsplit-window-right t)

(use-package evil
  :ensure t
  :init (evil-mode 1))

;; Vim-like keys inside Dired, Magit, help buffers, and friends.
(use-package evil-collection
  :ensure t
  :after evil
  :config (evil-collection-init))

;; SPACE leader, available in normal/visual/motion states. which-key shows
;; the rest after you press SPC and wait.
(use-package general
  :ensure t
  :after evil
  :config
  (general-create-definer tc-leader
    :states '(normal visual motion)
    :keymaps 'override
    :prefix "SPC")
  (tc-leader
    "SPC" '(execute-extended-command :wk "M-x")
    ":"   '(execute-extended-command :wk "M-x")

    "f" '(:ignore t :wk "file")
    "ff" '(find-file :wk "find file")
    "fs" '(save-buffer :wk "save")
    "fr" '(consult-recent-file :wk "recent files")
    "fd" '(dired-jump :wk "dired here")
    "fv" '(tc-markdown-view :wk "read markdown")

    "b" '(:ignore t :wk "buffer")
    "bb" '(consult-buffer :wk "switch buffer")
    "bd" '(kill-current-buffer :wk "kill buffer")
    "bi" '(ibuffer :wk "ibuffer")

    "p" '(:ignore t :wk "project")
    "pf" '(project-find-file :wk "find file")
    "pp" '(project-switch-project :wk "switch project")
    "pb" '(project-switch-to-buffer :wk "buffer")
    "pd" '(project-dired :wk "dired")
    "ps" '(tc-search-project :wk "search")

    "s" '(:ignore t :wk "search")
    "sp" '(tc-search-project :wk "project")
    "sl" '(consult-line :wk "buffer")

    "g" '(:ignore t :wk "git")
    "gg" '(magit-status :wk "status")

    "w" '(:ignore t :wk "window")
    "wd" '(delete-window :wk "delete")
    "wo" '(other-window :wk "other")
    "ws" '(split-window-below :wk "split below")
    "wv" '(split-window-right :wk "split right")
    "wq" '(quit-window :wk "quit")

    "c" '(:ignore t :wk "code")
    "ce" '(eglot :wk "eglot")

    "h" '(:ignore t :wk "help")
    "hk" '(describe-key :wk "describe key")
    "hb" '(describe-bindings :wk "bindings")
    "hf" '(describe-function :wk "function")
    "hv" '(describe-variable :wk "variable")))

;;; Editing ----------------------------------------------------------------

(use-package magit
  :ensure t
  :bind ("C-x g" . magit-status))

;; Built into Emacs 30+; no package needed.
(which-key-mode 1)
(setq which-key-idle-delay 0.3)

;; Built-in project/eglot/treesit are enough; no extra IDE layer.
(keymap-global-set "C-c e" #'eglot)
(keymap-global-set "C-x C-b" #'ibuffer)

(setq eglot-autoshutdown t
      eglot-events-buffer-size 0
      project-vc-extra-root-markers '(".project" "pyproject.toml" "package.json"))

;; A Markdown README can fence any language. Do not pop a "install this
;; grammar?" prompt for every missing one while it fontifies; installation
;; stays explicit via `M-x treesit-install-language-grammar'.
(setq treesit-auto-install-grammar nil)

;; Dired: human-readable, directories first, no wildcard surprises.
(setq dired-listing-switches "-alh --group-directories-first"
      dired-dwim-target t
      dired-kill-when-opening-new-dired-buffer t
      wdired-use-dired-vertical-movement 'sometimes)

;;; init.el ends here
