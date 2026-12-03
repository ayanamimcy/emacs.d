;;; init-notes.el --- 笔记（denote） -*- lexical-binding: t; -*-

;;; Commentary:
;; denote：一篇笔记一个文件，都放在 `my-notes-directory'（默认 ~/org/notes/）。
;; 文件名就是索引：日期时间--标题__关键词.org，比如 20261203T235849--emacs-配置__工具_emacs.org，
;; 不用数据库，ripgrep、dired、C-x b 都能直接找。org 和 Markdown 都支持。
;;
;; 按键（C-c n 前缀）：
;;   C-c n n  新建笔记（问标题和关键词）        C-c n m  新建 Markdown 笔记
;;   C-c n o  打开笔记（输入标题找，找不到就新建） C-c n s  全文搜索笔记
;;   C-c n l  插入指向另一篇笔记的链接            C-c n b  哪些笔记链接到这一篇（反向链接）
;;   C-c n r  改标题 / 关键词（同时改文件名）     C-c n d  在 dired 里打开笔记目录
;;
;; 和 org 的分工：inbox / tasks / journal 管日程和工作记录（C-c c），要长期留着、
;; 互相引用的内容写成 denote 笔记。

;;; Code:

(require 'init-custom)

(defvar denote-directory)
(defvar denote-file-type)
(declare-function denote-sluggify-title "denote")
(declare-function denote-rename-buffer "denote")

(defun my-notes-dir ()
  "笔记目录（以 / 结尾）。"
  (file-name-as-directory
   (expand-file-name (or my-notes-directory
                         (expand-file-name "notes/" my-org-directory)))))

;; denote 只去掉英文标点，中文标点会留在文件名里（“配置：笔记”）。也当成分隔符
(defun my-denote-sluggify-title (title)
  "像 `denote-sluggify-title'，另外把中文标点换成空格（之后变成连字符）。"
  (denote-sluggify-title
   (replace-regexp-in-string "[，。、；：？！“”‘’（）《》〈〉【】「」『』…—～·]+" " " title)))

(defun my-denote-markdown ()
  "新建 Markdown 笔记。"
  (interactive)
  (let ((denote-file-type 'markdown-yaml))
    (call-interactively #'denote)))

(defun my-notes-search ()
  "在笔记目录里全文搜索。"
  (interactive)
  (consult-ripgrep (my-notes-dir)))

(defun my-notes-dired ()
  "在 dired 里打开笔记目录。"
  (interactive)
  (dired (my-notes-dir)))

(defun my-notes-rename-buffer ()
  "buffer 名显示成笔记标题（而不是一长串文件名），保存后按新标题再改一次。
标题是从磁盘上的文件读的：新建的笔记要保存后才是标题，改了标题也是保存后才更新。"
  (denote-rename-buffer)
  (add-hook 'after-save-hook #'denote-rename-buffer nil t))

(defun my-notes-file-setup ()
  "打开笔记目录里的文件时，buffer 名显示成笔记标题。
放在 `find-file-hook' 上而不是一启动就开 `denote-rename-buffer-mode'，不为它在启动时加载 denote。"
  (when (and buffer-file-name
             (file-in-directory-p buffer-file-name (my-notes-dir)))
    (require 'denote)
    (my-notes-rename-buffer)))

(add-hook 'find-file-hook #'my-notes-file-setup)

(use-package denote
  :bind (("C-c n n" . denote)
         ("C-c n m" . my-denote-markdown)
         ("C-c n o" . denote-open-or-create)
         ("C-c n s" . my-notes-search)
         ("C-c n l" . denote-link)
         ("C-c n b" . denote-backlinks)
         ("C-c n r" . denote-rename-file)
         ("C-c n d" . my-notes-dired))
  :hook ((dired-mode . denote-dired-mode-in-directories) ; 笔记目录的 dired 里给日期、标题、关键词上色
         (denote-after-new-note . my-notes-rename-buffer))
  :init
  ;; 第一次用到 denote 时才设：my-notes-directory 可能在 custom.el 里改过
  (with-eval-after-load 'denote
    (setq denote-directory (my-notes-dir)
          denote-dired-directories (list (my-notes-dir))
          denote-file-type my-notes-file-type)
    (make-directory (my-notes-dir) t))
  :custom
  (denote-known-keywords nil)             ; 不预置关键词，用已有笔记里出现过的
  (denote-file-name-slug-functions '((title . my-denote-sluggify-title)))
  (denote-rename-buffer-format "%D%b"))   ; buffer 名：标题（没有标题时用日期），有反向链接时加标记

(provide 'init-notes)

;;; init-notes.el ends here
