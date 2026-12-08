;;; early-init.el --- Teal & Clay startup -*- lexical-binding: t; -*-

;; Keep startup allocation cheap and avoid frame resizes while the font
;; and theme settle.
(setq gc-cons-threshold (* 64 1024 1024))
(setq frame-inhibit-implied-resize t)

;; Load packages explicitly from init.el, after the MELPA archive is set up.
(setq package-enable-at-startup nil)

;; No splash; the scratch buffer is the first thing you see.
(setq inhibit-startup-screen t
      initial-scratch-message nil)

;; Minimal chrome. These are frame defaults, so daemon clients inherit them.
(add-to-list 'default-frame-alist '(menu-bar-lines . 0))
(add-to-list 'default-frame-alist '(tool-bar-lines . 0))
(add-to-list 'default-frame-alist '(vertical-scroll-bars . nil))
(add-to-list 'default-frame-alist '(horizontal-scroll-bars . nil))
(add-to-list 'default-frame-alist '(internal-border-width . 0))

;; Translucent background, fully opaque text. `alpha-background' is the
;; Emacs 29+ frame parameter that does this without touching glyph alpha;
;; this GTK3/Cairo build supports it. Picom supplies the compositing.
(add-to-list 'default-frame-alist '(alpha-background . 0.90))

;; Iosevka, matching Ghostty and the rest of the desktop. The font is set
;; here (rather than in init.el) so emacsclient frames started from the
;; daemon get it too.
(add-to-list 'default-frame-alist '(font . "Iosevka Nerd Font Mono-11"))
(add-to-list 'default-frame-alist '(width . 100))
(add-to-list 'default-frame-alist '(height . 34))

;;; early-init.el ends here
