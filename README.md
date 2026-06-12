# oh-my-terminal

终端环境一键配置工具，自动化搭建 ZSH 终端开发环境。

## 功能

| 步骤 | 说明 |
|------|------|
| 系统信息 | 展示 OS、Shell、终端模拟器、工具版本等 |
| oh-my-zsh | 检测 / 安装 / 配置 oh-my-zsh，多选插件和主题 |
| 终端软件 | 检测主流终端（Ghostty、iTerm2、Alacritty 等），可选安装 |
| Ghostty 配置 | 安装 Ghostty 时可选部署配置 + Nerd Font 字体 |
| tmux | 检测 / 安装 tmux |
| 字体 | Nerd Font 字体安装 |

## 目录结构

```
oh-my-terminal/
├── bin/
│   └── oh-my-terminal.sh       # 入口脚本
├── lib/
│   ├── ui.sh                   # UI 工具（颜色、提示、多选）
│   ├── logger.sh               # 日志（终端 + 文件）
│   ├── utils.sh                # 通用工具（JSON 解析、备份、结果追踪）
│   └── system.sh               # 系统信息采集
├── modules/
│   ├── info.sh                 # 系统信息展示
│   ├── oh-my-zsh.sh            # oh-my-zsh 全流程
│   ├── terminals.sh            # 终端软件检测与安装
│   ├── tmux.sh                 # tmux 检测与安装
│   └── fonts.sh                # 字体安装
├── config/
│   ├── terminals.json          # 终端软件定义
│   ├── oh-my-zsh-plugins.json  # 插件定义
│   └── oh-my-zsh-themes.json   # 主题定义
├── configs/
│   ├── zshrc.template          # .zshrc 模板
│   ├── p10k.zsh                # Powerlevel10k 配置
│   └── ghostty/
│       └── config              # Ghostty 配置
└── results/                    # 日志 & 备份输出
```

## 使用

```bash
cd oh-my-terminal
bash bin/oh-my-terminal.sh
```

## 自定义

### 添加终端软件

编辑 `config/terminals.json`，添加新条目：

```json
{
  "id": "hyper",
  "name": "Hyper",
  "description": "基于 Electron 的终端",
  "detect": "which hyper 2>/dev/null",
  "version_cmd": "hyper --version 2>/dev/null | head -1",
  "install": {
    "darwin": "brew install --cask hyper"
  },
  "homepage": "https://hyper.is",
  "has_config": false
}
```

### 添加 oh-my-zsh 插件

编辑 `config/oh-my-zsh-plugins.json`：

```json
{
  "id": "zsh-you-should-use",
  "name": "zsh-you-should-use",
  "repo": "https://github.com/MichaelAquilina/zsh-you-should-use",
  "description": "提醒使用已定义的 alias",
  "in_plugins_array": "true",
  "fpath_line": "",
  "extra_source": ""
}
```

字段说明：
- `in_plugins_array`: `"true"` 表示加入 `plugins=()` 数组
- `fpath_line`: 需要额外添加的 fpath 行（如 zsh-completions）
- `extra_source`: 需要在 oh-my-zsh source 之后额外 source 的文件（如 zsh-syntax-highlighting）

### 修改 .zshrc 模板

编辑 `configs/zshrc.template`，使用以下占位符：
- `{{ZSH_THEME}}` — 主题配置行
- `{{PLUGINS}}` — plugins 数组行
- `{{FPATH_LINES}}` — fpath 额外配置
- `{{EXTRA_SOURCES}}` — 额外 source 行

## 依赖

- macOS / Linux
- python3（JSON 解析，macOS 自带）
- git（插件/主题安装）
- Homebrew（macOS 推荐包管理器）

## 注意

- 覆盖配置前会自动备份到 `results/backup_*/` 目录
- 安装失败的项目会在最终汇总中显示官网地址和手动安装方式
- 所有操作均可跳过，不会强制安装
