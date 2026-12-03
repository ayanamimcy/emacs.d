;;; init-prog.el --- 写代码 -*- lexical-binding: t; -*-

;;; Commentary:
;; 项目（project.el）、tree-sitter 语法高亮、eglot（LSP：跳转、补全、报错）、flymake。
;; 语言服务器要自己装（见 README），装了的语言打开文件时自动启动 eglot。

;;; Code:

;; 项目：C-x p 开头，git 仓库就是一个项目
(use-package project
  :ensure nil
  :bind (:map project-prefix-map
         ("g" . consult-ripgrep)               ; 全文搜索，边输入边出结果
         ("m" . magit-project-status)
         ("t" . my-term-toggle))
  :custom
  ;; C-x p p 选完项目后接着做什么
  (project-switch-commands '((project-find-file "找文件" ?f)
                             (consult-ripgrep "搜索" ?g)
                             (project-dired "目录" ?d)
                             (magit-project-status "Magit" ?m)
                             (my-term-toggle "终端" ?t))))

;; 按 .editorconfig 设置缩进等
(use-package editorconfig
  :ensure nil
  :hook (after-init . editorconfig-mode))

;; 缩进宽度：项目没写 .editorconfig 时，按文件里已有的缩进猜（2 格、4 格、tab），
;; 不在配置里写死某个项目的风格。优先级：文件变量 / .dir-locals.el / .editorconfig > 猜的 > 模式默认。
;; 挂在 prog-mode-hook 上：这时文件变量、目录变量和 editorconfig 还没应用，它们后应用，会覆盖猜的结果。
;; 只用在 dtrt-indent 专门支持的模式（C/C++、JS/TS、Go、Rust、Shell、CSS 等）；
;; Python 自己会猜，elisp 不需要
(defvar dtrt-indent-hook-mapping-list)

(defun my-dtrt-indent-maybe ()
  "当前模式是 dtrt-indent 专门支持的，就按文件内容猜缩进宽度。"
  (require 'dtrt-indent)
  (when (seq-some (lambda (entry)
                    (and (not (eq (car entry) 'default))
                         (derived-mode-p (car entry))))
                  dtrt-indent-hook-mapping-list)
    (dtrt-indent-mode 1)))

(use-package dtrt-indent
  :defer t
  :hook (prog-mode . my-dtrt-indent-maybe)
  :custom (dtrt-indent-verbosity 0))       ; 不在回显区报告猜的结果

;; tree-sitter：更准确的语法高亮和缩进。第一次打开某种语言的文件时询问是否下载语法
;; （需要 C 编译器：Mac 上是 Xcode Command Line Tools）
(use-package treesit-auto
  :hook (after-init . global-treesit-auto-mode)
  :custom
  (treesit-auto-install 'prompt)
  ;; 只管用得到的语言。不在表里的语言保持原来的模式，不询问下载。
  ;; 不只是少问几次：缺语法时 treesit-auto 不管回答什么都会 revert 一次 buffer（major mode 初始化两遍），
  ;; 而且每打开一个文件都要把表里的语言检查一遍。markdown 不放进来，继续用 gfm-mode。
  ;; 一次装齐表里的语法：M-x treesit-auto-install-all
  (treesit-auto-langs '(bash c cpp cmake css dockerfile go gomod html javascript json
                        python rust toml tsx typescript yaml))
  :config
  ;; Emacs 没有自带模式的语言（TypeScript 等）直接用 tree-sitter 模式打开，打开时才会询问下载语法。
  ;; 有自带模式的（Python 等）由 treesit-auto 决定：有语法就切换，没有就询问，不下载就保持原来的模式
  (treesit-auto-add-to-auto-mode-alist
   (seq-keep (lambda (recipe)
               (let ((lang (treesit-auto-recipe-lang recipe)))
                 (and (memq lang treesit-auto-langs)
                      (not (seq-some #'fboundp (ensure-list (treesit-auto-recipe-remap recipe))))
                      lang)))
             treesit-auto-recipe-list))
  ;; 语法还没装时的"Cannot activate tree-sitter"只记到 *Warnings*，不弹窗口
  (add-to-list 'warning-suppress-types '(treesit)))

;; LSP
(defun my-eglot-ensure ()
  "能找到这种语言的语言服务器时才启动 eglot，没装的语言不提示。
没有文件的 buffer（*scratch* 等）和 elisp 不用 LSP，连 eglot 都不加载。"
  (when (and buffer-file-name
             (not (derived-mode-p 'emacs-lisp-mode 'lisp-data-mode)))
    (require 'eglot)
    (when (ignore-errors
            (let ((program (car (nth 3 (eglot--guess-contact)))))
              (and (stringp program)
                   (if (file-name-absolute-p program)   ; 项目 node_modules 里的程序
                       (file-executable-p program)
                     (executable-find program)))))
      (eglot-ensure))))

;; TypeScript 7（Go 写的原生版本）自带 LSP：`tsc --lsp --stdio'，预览版叫 tsgo。
;; typescript-language-server 依赖 6.x 及以前的 tsserver，用不了 7。
;; 按顺序找：离文件最近的 node_modules 里的 tsgo → 那里的 typescript 是 7.x 时用它的 tsc
;; → PATH 里的 tsgo → typescript-language-server（项目还在用 5.x/6.x 时）
(defun my-ts-node-bin (name)
  "离当前文件最近的 node_modules/.bin/NAME，可执行时返回绝对路径。"
  (when-let* ((dir (locate-dominating-file default-directory
                                           (concat "node_modules/.bin/" name)))
              (bin (expand-file-name (concat "node_modules/.bin/" name) dir)))
    (and (file-executable-p bin) bin)))

(defun my-ts-7-p ()
  "离当前文件最近的 node_modules 里装的 typescript 是不是 7 以上。"
  (when-let* ((dir (locate-dominating-file default-directory
                                           "node_modules/typescript/package.json"))
              (json (expand-file-name "node_modules/typescript/package.json" dir)))
    (ignore-errors
      (>= (string-to-number
           (gethash "version" (with-temp-buffer
                                (insert-file-contents json)
                                (json-parse-buffer))))
          7))))

(defun my-ts-server-contact (&rest _)
  "TypeScript/JavaScript 的语言服务器，优先 TypeScript 7。"
  (let ((bin (or (my-ts-node-bin "tsgo")
                 (and (my-ts-7-p) (my-ts-node-bin "tsc"))
                 (executable-find "tsgo"))))
    (if bin
        (list bin "--lsp" "--stdio")
      '("typescript-language-server" "--stdio"))))

(use-package eglot
  :ensure nil
  :hook (prog-mode . my-eglot-ensure)
  :bind (:map eglot-mode-map
         ("C-c e a" . eglot-code-actions)
         ("C-c e r" . eglot-rename)
         ("C-c e f" . eglot-format-buffer))
  :custom
  (eglot-autoshutdown t)                    ; 项目的文件都关了就停掉语言服务器
  (eglot-events-buffer-config '(:size 0))   ; 不记通信日志，快一些
  ;; 不用“输入时格式化”：eglot 每按一次回车都同步等语言服务器返回，clangd 要约 250ms，
  ;; 界面会顿一下（忽略后 3ms）。换行后的缩进由 Emacs 的模式自己做
  (eglot-ignored-server-capabilities '(:documentOnTypeFormattingProvider))
  :config
  ;; 换掉自带的 TypeScript/JavaScript 设置（见上面 `my-ts-server-contact'）
  (add-to-list 'eglot-server-programs
               '(((js-mode :language-id "javascript")
                  (js-ts-mode :language-id "javascript")
                  (tsx-ts-mode :language-id "typescriptreact")
                  (typescript-ts-mode :language-id "typescript"))
                 . my-ts-server-contact)))

;; 报错：M-n / M-p 跳到下一个 / 上一个错误
(use-package flymake
  :ensure nil
  :bind (:map flymake-mode-map
         ("M-n" . flymake-goto-next-error)
         ("M-p" . flymake-goto-prev-error)))

(provide 'init-prog)

;;; init-prog.el ends here
