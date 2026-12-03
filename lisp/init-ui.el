;;; init-ui.el --- 界面 -*- lexical-binding: t; -*-

;;; Commentary:
;; 字体、主题、mode-line、图标。

;;; Code:

(require 'cl-lib)
(require 'init-const)
(require 'init-custom)
(require 'init-funcs)

;;; 顶部留白

;; early-init.el 给 Linux 图形窗口打开了一行 tab bar，这里把它变成约 9 像素高的空白：
;; 内容只有一个空格，字号 5.5pt，背景跟正文一样。要用 tab-bar-mode 的话把这段去掉。
;; 底部（echo area）没法这样做：mini-window 的高度由 resize-mini-windows 自动收回。
(defun my-tab-bar-padding ()
  "tab bar 的内容：一个空白项。"
  '((my-padding menu-item " " ignore)))

(setq tab-bar-format '(my-tab-bar-padding))

(defun my-tab-bar-padding-face ()
  "让 tab bar 变成跟背景同色的窄条（主题会改 tab-bar face，换主题后重设）。"
  (set-face-attribute 'tab-bar nil :inherit 'default :height 55 :box nil
                      :background 'unspecified :foreground 'unspecified))

(my-tab-bar-padding-face)
(add-hook 'after-load-theme-hook #'my-tab-bar-padding-face)

;;; 字体

(defun my-setup-fonts ()
  "设置字体。daemon 下每开一个图形窗口都会调用。"
  (when (display-graphic-p)
    (let ((font (cl-find-if #'font-available-p
                            (list my-font "SF Mono" "Menlo" "Hack" "DejaVu Sans Mono"))))
      (when font
        (set-face-attribute 'default nil :family font :height my-font-size)
        (set-face-attribute 'fixed-pitch nil :family font)
        ;; 中文、日文也用这个字体，不让系统挑别的 CJK 字体（宽度会对不齐）
        (dolist (charset '(han kana cjk-misc bopomofo))
          (set-fontset-font t charset (font-spec :family font)))))
    (cl-loop for font in '("Apple Color Emoji" "Noto Color Emoji")
             when (font-available-p font)
             return (set-fontset-font t 'emoji (font-spec :family font) nil 'prepend))))

(my-setup-fonts)
(add-hook 'window-setup-hook #'my-setup-fonts)
(add-hook 'server-after-make-frame-hook #'my-setup-fonts)

;;; 主题

(use-package doom-themes
  :custom
  (doom-themes-enable-bold t)
  (doom-themes-enable-italic t)
  :config
  (doom-themes-org-config))

;; Mac 的透明标题栏按 ns-appearance 决定文字颜色，换主题后跟着背景色改
(defun my-refresh-ns-appearance ()
  "按当前主题的背景色设置标题栏的亮/暗。"
  (when-let* ((rgb (color-name-to-rgb (face-background 'default nil t))))
    (let ((mode (if (color-dark-p rgb) 'dark 'light)))
      (setf (alist-get 'ns-appearance default-frame-alist) mode)
      (modify-all-frames-parameters `((ns-appearance . ,mode))))))

(when sys/macp
  (add-hook 'after-load-theme-hook #'my-refresh-ns-appearance))

;; 终端里（emacsclient -nw）不画主题的背景色，用终端自己的，半透明的终端背景才能透出来。
;; 只在暗色主题时这样做：亮色主题的深色文字放在暗色终端上看不清
(defun my-tty-use-terminal-background (&optional frame)
  "终端里的 FRAME（默认所有 frame）用暗色主题时，默认背景改用终端自己的。"
  (dolist (f (if frame (list frame) (frame-list)))
    (unless (display-graphic-p f)
      (let ((bg (face-background 'default f)))
        (when (and bg (not (string-prefix-p "unspecified" bg))
                   (color-dark-p (color-name-to-rgb bg f)))
          (set-face-background 'default "unspecified-bg" f))))))

(add-hook 'after-make-frame-functions #'my-tty-use-terminal-background)
(add-hook 'after-load-theme-hook #'my-tty-use-terminal-background)
(add-hook 'window-setup-hook #'my-tty-use-terminal-background)

(defun my-load-theme (theme)
  "关掉其他主题，加载 THEME。"
  (mapc #'disable-theme custom-enabled-themes)
  (load-theme theme t))

(defun my-apply-system-theme (appearance)
  "按 macOS 的外观 APPEARANCE（light 或 dark）切换主题。"
  (my-load-theme (if (eq appearance 'dark) my-theme-dark my-theme-light)))

(defun my-toggle-theme ()
  "在亮色和暗色主题之间切换。"
  (interactive)
  (my-load-theme (if (memq my-theme-dark custom-enabled-themes)
                     my-theme-light
                   my-theme-dark)))

(pcase my-theme
  ('system
   ;; emacs-plus 提供 ns-system-appearance 和外观变化时的 hook
   (if (boundp 'ns-system-appearance-change-functions)
       (progn
         (my-apply-system-theme (bound-and-true-p ns-system-appearance))
         (add-hook 'ns-system-appearance-change-functions #'my-apply-system-theme))
     (my-load-theme my-theme-light)))
  ('light (my-load-theme my-theme-light))
  ('dark (my-load-theme my-theme-dark))
  (_ (my-load-theme my-theme)))

(keymap-global-set "<f5>" #'my-toggle-theme)

;;; mode-line 和图标

(use-package nerd-icons
  :when my-icon)

(use-package doom-modeline
  :hook (after-init . doom-modeline-mode)
  :custom
  (doom-modeline-icon my-icon)
  (doom-modeline-minor-modes nil)
  (doom-modeline-buffer-file-name-style 'truncate-upto-project))

;;; 其他

(setq frame-title-format '("%b — Emacs"))
(column-number-mode 1)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)
(pixel-scroll-precision-mode 1)

;; Ctrl+滚轮和触摸板双指捏合都不调字号（容易误碰）。去掉 mwheel 里的 text-scale（Ctrl）和
;; global-text-scale（Ctrl+Meta），要用 setopt 才会重新绑定按键；再把这些事件绑成 ignore，
;; 免得提示 "C-<wheel-up> is undefined"。要调字号用 C-x C-= / C-x C-- / C-x C-0
(setopt mouse-wheel-scroll-amount
        (seq-remove (lambda (x) (memq (cdr-safe x) '(text-scale global-text-scale)))
                    mouse-wheel-scroll-amount))
(dolist (key '("C-<wheel-up>" "C-<wheel-down>" "C-M-<wheel-up>" "C-M-<wheel-down>"
               "C-<mouse-4>" "C-<mouse-5>" "C-M-<mouse-4>" "C-M-<mouse-5>"
               "<pinch>" "C-<pinch>" "M-<pinch>" "S-<pinch>"))
  (keymap-global-set key #'ignore))

(provide 'init-ui)

;;; init-ui.el ends here
