# emacs.d

个人 Emacs 配置，Mac 和 Linux 共用。主要用途：日程管理、工作记录、笔记、博客，加上轻量写代码。

分层加载，选项集中在 `init-custom.el`，每台机器的差异写在不进 git 的 `custom.el`。需要 **Emacs 30.1 以上**。

## 安装

### Mac（主力）

```sh
brew tap d12frosted/emacs-plus
brew install emacs-plus ripgrep coreutils
brew install --cask font-sarasa-gothic font-symbols-only-nerd-font

git clone git@github.com:ayanamimcy/emacs.d.git ~/.config/emacs
```

按 `brew` 安装完提示的方法把 Emacs.app 放进“应用程序”。第一次启动会自动下载所有包，要等一两分钟。

系统设置 → 键盘 → 键盘快捷键 → 修饰键：把 **Caps Lock 改成 Control**。

tree-sitter 语法要在本机编译，需要 C 编译器：`xcode-select --install`。装语法见下面的
[tree-sitter 语法](#tree-sitter-语法每台电脑装一次)。

### Linux（CachyOS，偶尔用）

```sh
sudo pacman -S --needed emacs-wayland ttf-sarasa-gothic ttf-nerd-fonts-symbols-mono ripgrep
git clone git@github.com:ayanamimcy/emacs.d.git ~/.config/emacs
systemctl --user enable --now emacs      # 常驻 daemon
```

之后用 `emacsclient -c`（图形窗口）或 `emacsclient -t`（终端）打开。从 Mac 上用：

```sh
ssh <这台机器> -t emacsclient -t
```

在终端里用时 Cmd 当不了 Meta，要在终端程序里把 **Option 设成 Meta**（iTerm2：Profiles → Keys → Left Option key = Esc+；
Ghostty：`macos-option-as-alt = true`）。复制的内容会通过 OSC 52 送到 Mac 剪贴板（iTerm2 要在设置里允许终端访问剪贴板；Terminal.app 不支持）。

### tree-sitter 语法（每台电脑装一次）

语法是在本机编译出来的二进制文件（Linux 上是 `.so`，Mac 上是 `.dylib`），放在配置目录的 `tree-sitter/` 里，
**不进 git**，换一台电脑要重新装。需要联网和 C 编译器（Mac：`xcode-select --install`；Linux 一般已经有 gcc）。
同一台电脑上开多少个终端、`emacsclient` 窗口都不用再装。

1. 拉取最新配置（`M-x my-update-config`，或在配置目录里 `git pull`），重启 Emacs
   （Linux 的 daemon：`systemctl --user restart emacs`）。
2. `M-x treesit-auto-install-all`：按 `init-prog.el` 里的 `treesit-auto-langs` 一次装齐，要几分钟。
3. 第一次打开 JS 文件时会问要不要装 `jsdoc`（文档注释的高亮，不在上面的表里），答 `y`。

不一次装齐也行：打开某种语言的文件时会问要不要下载语法，答 `y` 只装这一种。

**装的版本**：Emacs 31 的 tree-sitter 模式各自指定了测试过的语法版本，但要这个模式加载过才知道，
所以 `treesit-auto-install-all` 对还没加载过的语言装的是语法仓库的最新版，一般没问题。
万一某种语言打开后高亮不对，或者 `*Warnings*` 里有 tree-sitter 的 query 错误：先打开一个这种语言的文件
（对应的模式就加载了），再 `M-x treesit-install-language-grammar` 重新装这一种（这时用的是 Emacs 指定的版本；
问安装目录时直接回车，用默认的 `tree-sitter/`），然后重启 Emacs。

## 结构

```
early-init.el          启动早期：GC、去掉工具栏
init.el                入口，按顺序加载下面的模块
custom-example.el      custom.el 的模板
lisp/
  init-const.el        系统判断 sys/macp、sys/linuxp
  init-custom.el       所有选项（my-*）
  init-funcs.el        工具函数、管理配置的命令
  init-package.el      读 custom.el、软件源、use-package
  init-base.el         编码、备份、历史、server、Mac 键位
  init-ui.el           字体、主题、mode-line、图标
  init-edit.el         自动重新载入、撤销树、快速跳转
  init-completion.el   vertico / orderless / consult / embark，支持拼音首字母
  init-calendar.el     农历、中国和日本节假日
  init-org.el          日程、任务、capture、工作记录
  init-markdown.el     Markdown
  init-notes.el        笔记（denote）
  init-dired.el        文件管理（dired）
  init-shell.el        终端（eat）
  init-vcs.el          git（magit、diff-hl）
  init-prog.el         项目、tree-sitter、eglot、flymake
```

### 本机设置

- `custom.el`：第一次启动时从 `custom-example.el` 复制，**不进 git**。改 org 目录、字号、主题等用 `setq` 写在这里，
  选项见 `lisp/init-custom.el`。`M-x my-open-custom` 打开。
- `custom-post.el`：可选，所有模块加载完后才加载，用来覆盖模块里的设置。

### 更新

- 配置：`M-x my-update-config`（`git pull`），然后重启 Emacs
- 包：`M-x package-upgrade-all`

## org 文件

都在 `my-org-directory`（默认 `~/org/`），同步由自己负责：

| 文件 | 用途 |
|---|---|
| `inbox.org` | 所有临时想法、任务先记到这里 |
| `tasks.org` | 整理后的任务和日程 |
| `journal.org` | 工作记录，按年/月/日自动分层 |

agenda 读 `inbox.org` 和 `tasks.org`。文件不存在时第一次 capture 会自动创建。

任务状态：`TODO` → `NEXT`（正在做）→ `WAIT`（等别人，要写原因）→ `DONE` / `CANCELLED`。
iOS 上用 Beorg 时，要在 Beorg 的设置里加上 `NEXT`、`WAIT`、`CANCELLED`。

**在 agenda 里显示节假日**：在 `tasks.org` 里加一个标题：

```org
* 节假日
:PROPERTIES:
:CATEGORY: 假日
:END:
%%(org-calendar-holiday)
```

### 图片

截图复制到剪贴板后，在 org 文件里按 `C-c y` 粘贴；或者把图片文件从访达 / Dolphin 拖进 Emacs。
图片都复制到 **org 文件旁边的 `img/`** 目录，插入相对路径的链接，同步到别的电脑、导出博客都能用：

```
~/org/
  journal.org
  img/
    journal-20261021-103512.png   粘贴的：文件名-日期-时间
    Screenshot.png                拖进来的：保留原名，重名时加 -1、-2
```

- 打开文件时自动显示图片，原始大小、但不超过窗口宽度。单张图在链接上面一行写 `#+attr_org: :width 300` 指定宽度。
  `C-c C-x C-v` 切换显示 / 不显示。
- 拖进来的不是图片时，会问要附件、打开还是只插入链接。
- 截图到剪贴板：Mac `⌘⌃⇧4`，Linux 用 Spectacle 截图后复制。
- 终端里的 Emacs（`emacsclient -t`）显示不了图片，只能看到链接。

## 笔记（denote）

一篇笔记一个文件，放在 `~/org/notes/`（`custom.el` 里 `my-notes-directory` 可以改），跟着 org 目录一起同步。
**文件名就是索引**：`日期时间--标题__关键词.org`，比如
`20261203T235849--emacs-配置-笔记方案__工具_emacs.org`，不用数据库，`C-x b`、dired、全文搜索都能直接找，
拼音首字母也能匹配标题。默认是 org，`C-c n m` 新建 Markdown 笔记（`my-notes-file-type` 可以把默认改成 Markdown）。

| 按键 | 作用 |
|---|---|
| `C-c n n` | 新建笔记：输入标题，再选关键词（可以选已有的，也可以输入新的，逗号分隔） |
| `C-c n m` | 新建 Markdown 笔记 |
| `C-c n o` | 打开笔记：输入标题找，找不到就新建 |
| `C-c n s` | 在笔记里全文搜索 |
| `C-c n l` | 插入指向另一篇笔记的链接 |
| `C-c n b` | 反向链接：哪些笔记链接到这一篇 |
| `C-c n r` | 改标题 / 关键词，文件名和文件头一起改 |
| `C-c n d` | 在 dired 里打开笔记目录（日期、标题、关键词分别上色） |

- 打开的笔记 buffer 名显示成标题（前面有 `[D]`），有反向链接时后面带 `<-->`。改了标题，保存后 buffer 名跟着变；
  要连文件名一起改用 `C-c n r`。
- 链接按 ID 指向笔记，改标题、改关键词都不会断。
- 和 org 文件的分工：日程、任务、工作记录还是 inbox / tasks / journal（`C-c c`）；要长期留着、
  互相引用的内容写成笔记。

## AI 助手（gptel）

`lisp/init-ai.el`。后端全部在 `custom.el` 里配：`my-ai-backends`（名字、类型、地址、key、模型列表）和
`my-ai-default`（默认后端和模型），写法见 `custom-example.el`。OpenAI 兼容接口（各种代理、llama.cpp、vLLM）用默认的
`openai` 类型，另外支持 `anthropic`、`gemini`、`ollama`。key 也可以不写在 custom.el，写
`:key gptel-api-key-from-auth-source` 从 `~/.authinfo.gpg` 里按 host 读。改完 `M-x my-ai-setup` 立即生效。

| 按键 | 作用 |
|---|---|
| `C-c i i` | 打开对话 buffer（org 格式，`my-ai-default-mode` 可改） |
| `C-c i s` | 发送：光标之前的内容，或选中的文字（在任何 buffer 里都能用） |
| `C-c i m` | gptel 菜单：换模型 / 后端、系统提示、把回复输出到哪里 |
| `C-c i r` | 改写选中的文字（润色、翻译、改代码），可以对比后接受 |
| `C-c i a` | 把选中的文字或当前 buffer 加进上下文 |
| `C-c i k` | 中止正在进行的请求 |

### Claude Code（claude-code-ide）

`lisp/init-claude.el`。在 Emacs 里跑 Claude Code CLI（[claude-code-ide.el](https://github.com/manzaltu/claude-code-ide.el)），
通过 MCP 和 Emacs 连起来：Claude 知道当前文件和选中的行，改代码时弹 ediff（可以先改它的方案再接受），
还能调用 xref（LSP 跳转 / 查引用）、imenu、tree-sitter。终端用 Ghostel。

- Ghostel 首次使用时会提示安装动态模块。macOS 和常见 Linux 平台可直接下载预编译模块。
- 需要本机装好 Claude Code（`claude` 在 PATH 里，第一次在终端里运行一次 `claude` 登录）。每台机器各装各的。
- 包不在软件源里，Emacs 30 以上用 use-package 的 `:vc` 从 GitHub 装，第一次启动时自动 clone；
  升级 `M-x package-vc-upgrade RET claude-code-ide`。Emacs 29 及以下不加载。
- 按项目（git 仓库）开会话，同一个项目可以开多个，buffer 名 `*claude-code[项目名]*`。

| 按键 | 作用 |
|---|---|
| `C-c i c` | 菜单：开新会话、继续上次 / 恢复以前的对话、显示 / 隐藏窗口、切换会话、停止 |
| `M-x claude-code-ide` | 在当前项目开一个会话（已经有的话再开一个） |
| `M-x claude-code-ide-send-prompt` | 在 minibuffer 里写一句发给 Claude |
| `M-x claude-code-ide-insert-at-mentioned` | 把选中的文字发到 Claude 的输入框 |
| `C-c C-x`（Claude 终端里） | 不再把当前文件 / 选中的行告诉 Claude |
| ediff 里 `q` | 看完 Claude 的修改方案后退出，`y` 接受（B 里自己改过的部分一起提交）、`n` 拒绝 |

## 常用按键

更完整的速查（Emacs 基础、本配置的按键、Org 按键和语法，可筛选）：[Emacs 与 Org 速查](https://claude.ai/artifact/NKVCaoywSZhVnuGnebscKe)

| 按键 | 作用 |
|---|---|
| `C-h t` | 内置教程 |
| `C-h k` 再按一个键 | 查这个键是做什么的 |
| `C-c c` | capture：`t` 任务、`n` 随手记、`j` 工作记录、`m` 会议 |
| `C-c a` | agenda |
| `C-c o d` | 今天：日程 + 正在做 + 收件箱 |
| `C-c o i` / `C-c o t` | 打开 inbox / tasks |
| `C-c o s` | 在 org 目录里全文搜索 |
| `C-c o h` | 在所有任务的标题里跳转 |
| `C-c n n` / `C-c n o` / `C-c n s` | 新建 / 打开 / 搜索笔记（见[笔记](#笔记denote)） |
| `C-c C-t` | 改任务状态 |
| `C-c C-s` / `C-c C-d` | 设开始日期 / 截止日期 |
| `C-c C-w` | 把条目移到别的标题下（整理收件箱） |
| `C-c y` | 在 org 里粘贴剪贴板里的截图（存到 `img/`） |
| `C-x b` | 切换 buffer / 最近的文件 |
| `C-s` / `M-s l` | 在当前文件里搜索：列出所有匹配的行，浮在窗口中间，支持拼音首字母。选中了文字时用它作为关键词；`M-n` 按一次填入当前行、两次填入光标处的词 |
| `C-r` / `C-M-s` | 原来的逐个跳转搜索（向上 / 正则）。搜索中按 `M-s l` 带着已输入的词转到上面的列表，`M-e` 从搜索历史里选 |
| `M-s r` | 在当前项目 / 目录里全文搜索 |
| `C-;` | 跳到屏幕上的某个位置（支持拼音首字母） |
| `C-.` | 对当前候选项执行动作 |
| `C-x u` | 撤销树 |
| `F5` | 切换亮色 / 暗色主题 |
| `C-x C-=` / `C-x C--` / `C-x C-0` | 放大 / 缩小 / 还原字号（Ctrl+滚轮、触摸板捏合不调字号，免得误碰） |
| `` C-` `` / `C-c t` | 在底部弹出 / 收起终端（终端里的 Emacs 只能用 `C-c t`） |
| `C-x d` / `C-x C-j` | 打开目录 / 当前文件所在的目录 |
| `C-x g` | magit：当前仓库的状态 |
| `C-c g` | magit：当前文件的 blame、历史等 |
| `C-x p p` | 切换项目 |
| `C-x p f` / `C-x p g` | 在项目里找文件 / 全文搜索 |
| `M-.` / `M-,` | 跳到定义 / 跳回来 |
| `M-n` / `M-p` | 下一个 / 上一个错误 |
| `C-c e r` / `C-c e a` / `C-c e f` | 重命名 / 代码操作 / 格式化（需要语言服务器） |

补全时可以用拼音首字母筛选中文，比如 `gzjl` 能匹配“工作记录”。

org 里只有 `a_{b}` / `a^{b}` 显示成上下标，`a_b` 原样显示（导出也是）。

### 浮动窗口

图形界面里，补全列表（`M-x`、`C-x b`、查找文件等）、按键提示（which-key）和 magit 的命令菜单显示在窗口中间偏下的
浮动窗口（child frame，vertico-posframe / which-key-posframe / transient-posframe）里。终端里（`emacsclient -t`）
用不了浮动窗口，自动在底部显示。daemon 每开一个窗口都会重新判断。
想一直在底部显示：`custom.el` 里 `(setq my-completion-style 'minibuffer)`。

Mac 上 Cmd 是 Meta（`M-x` 就是 Cmd+X），Option 是 Super。

终端里（`emacsclient -nw`）用暗色主题时不画主题的背景色，直接用终端自己的背景，半透明的终端（比如 Ghostty 的 `background-opacity`）能透出来；亮色主题照常画背景。

## 文件管理

dired 里常用：`RET` 打开、`^` 上一级、`m` / `u` 标记 / 取消、`C` 复制、`R` 重命名或移动、
`D` 删除（删到废纸篓）、`+` 新建目录、`C-x C-q` 把列表当文本改（批量重命名，`C-c C-c` 保存）。
两个 dired 窗口并排时，复制和移动的目标默认是另一个窗口。Mac 上装了 coreutils 才会把目录排在前面。

## 写代码

- **补全**：写代码时输入两个字符自动弹出候选；写文字时按 `TAB`（已经缩进好时）或 `C-M-i` 才弹出。
- **tree-sitter**：第一次打开某种语言的文件时会问要不要下载这种语言的语法（下载后在本机编译，几秒钟），
  装好后高亮和缩进更准确（重新打开文件生效）。不下载也能用，用的是原来的模式；Go、Rust、TypeScript 这些
  Emacs 没有自带模式的语言除外，要下载语法才有高亮。语法放在配置目录的 `tree-sitter/` 里。
  只管 `init-prog.el` 里 `treesit-auto-langs` 列出的语言（其他语言用原来的模式，不询问），
  `M-x treesit-auto-install-all` 一次装齐（每台电脑各装一次，见[安装](#tree-sitter-语法每台电脑装一次)）。
  C/C++ 建议装上：大文件里 tree-sitter 模式比原来的模式快得多。
- **缩进宽度**：项目里有 `.editorconfig`（或 `.dir-locals.el`、文件变量）就按它的；没有的话按文件里已有的缩进
  猜（2 格、4 格还是 tab，dtrt-indent），C/C++、JS/TS、Go、Rust、Shell、CSS 等都适用；Python 自己会猜。
  不会按语言服务器格式化（clangd 没有 `.clang-format` 时用 2 格的 LLVM 风格，`C-c e f` 会把整个文件改成它的风格）。
- **eglot（LSP）**：打开代码文件时，装了对应语言服务器的自动连上，提供跳转、补全、报错、重命名；
  没装的语言不会提示。常用的语言服务器：

  | 语言 | 语言服务器 | Mac 安装 |
  |---|---|---|
  | Python | basedpyright 或 pylsp | `uv tool install basedpyright` |
  | TypeScript 7 / JavaScript | TypeScript 自带（`tsc --lsp`） | 项目里装 `typescript@7`，或 `npm i -g @typescript/native-preview`（tsgo） |
  | TypeScript 6 及以前 | typescript-language-server | `npm i -g typescript-language-server typescript` |
  | Go | gopls | `go install golang.org/x/tools/gopls@latest` |
  | Rust | rust-analyzer | `rustup component add rust-analyzer` |
  | C / C++ | clangd | Xcode Command Line Tools 自带 |
  | Bash | bash-language-server | `npm i -g bash-language-server` |

  Mac 上从 Dock 启动的 Emacs 会从登录 shell 读取 PATH，装在 `~/.local/bin`、`~/go/bin` 等处的程序也能找到。
  TypeScript 先找离文件最近的 `node_modules`：有 tsgo，或者 typescript 是 7.x，就用项目里的；
  都没有时用 PATH 里的 tsgo，再没有才用 typescript-language-server。
- **magit**：`C-x g` 打开状态页，`s` 暂存、`u` 取消暂存、`c c` 提交（写完说明 `C-c C-c`）、`P p` push、
  `F p` pull、`l l` 看历史，`?` 列出所有命令。行号旁边的颜色条标出改过的行。
- **终端**：`` C-` `` 在底部弹出终端，在项目里时目录是项目根目录，每个项目一个终端。
  终端里按键基本都发给 shell，`C-x`、`M-x` 等仍是 Emacs 的；`C-c C-e` 切到可以像普通 buffer 一样移动、复制的模式，`C-c C-j` 回来。

## 以后

1. 博客：ox-hugo + Hugo
