;;; early-init.el --- 启动早期设置 -*- lexical-binding: t; no-byte-compile: t -*-

;;; Commentary:
;; 在包系统和图形界面初始化之前加载。

;;; Code:

;; 启动期间暂停 GC，启动完由 gcmh 接管（见 init-base.el）。
;; gc-cons-percentage gcmh 不管，启动完要自己改回默认的 0.1，
;; 否则堆越大两次 GC 之间允许分配的越多（堆的一半），内存一直偏高
(setq gc-cons-threshold most-positive-fixnum
      gc-cons-percentage 0.5)
(add-hook 'emacs-startup-hook (lambda () (setq gc-cons-percentage 0.1)))

;; 有 .el 比 .elc 新时加载 .el
(setq load-prefer-newer noninteractive)

;; 后台原生编译的警告（多是第三方包没跟上新版 Emacs 的过时宏、参数个数）不弹 *Warnings*，
;; 只记在 *Async-native-compile-log*；编译照常进行，失败的文件照样用 .elc
(setq native-comp-async-report-warnings-errors 'silent)

;; 界面：不要工具栏和滚动条；Mac 的菜单栏在屏幕顶部，保留
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)
(setq tool-bar-mode nil
      scroll-bar-mode nil)
(unless (eq system-type 'darwin)
  (push '(menu-bar-lines . 0) default-frame-alist)
  (setq menu-bar-mode nil))
(when (eq system-type 'darwin)
  (push '(ns-transparent-titlebar . t) default-frame-alist))
;; Linux 图形窗口顶部留一条空的 tab bar 当上边距（见 init-ui.el）：KDE 下窗口没有标题栏，
;; 不留的话第一行直接顶在窗口上沿。internal-border-width 只能四边一起加，左右不想动；
;; 只给 pgtk/x 的 frame，终端里（emacsclient -nw）不占行
(dolist (ws '(pgtk x))
  (push '(tab-bar-lines . 1) (alist-get ws window-system-default-frame-alist)))

(setq inhibit-startup-screen t
      inhibit-startup-echo-area-message user-login-name
      initial-scratch-message nil
      frame-inhibit-implied-resize t
      frame-resize-pixelwise t)

;;; early-init.el ends here
