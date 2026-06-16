# oh-my-terminal

终端环境一键配置工具，自动化搭建 ZSH 终端开发环境。

## 执行流程：Plan → Review → Execute → Summary

```
┌──────────────────────────────────────────────────────┐
│  Phase 1: Plan 收集选择 (不安装)                       │
│                                                      │
│  module_info_run()          显示系统信息               │
│  module_oh_my_zsh_plan()    询问 oh-my-zsh 配置        │
│  module_terminals_plan()    询问终端软件选择            │
│  module_tmux_plan()         询问 tmux 安装             │
│         │                                            │
│         ▼ 全部选择存入 TASKS[] 队列                    │
├──────────────────────────────────────────────────────┤
│  Phase 2: Review 审查计划                              │
│                                                      │
│  task_print_plan()          展示所有待执行操作          │
│  ui_confirm "确认执行？"     用户最终确认              │
├──────────────────────────────────────────────────────┤
│  Phase 3: Execute 统一执行                             │
│                                                      │
│  task_execute_all()         遍历 TASKS[] 逐个执行      │
│         │                                            │
│         ▼ 每个操作的结果存入 RESULT_ITEMS[]            │
├──────────────────────────────────────────────────────┤
│  Phase 4: Summary 结果汇总                             │
│                                                      │
│  result_print_summary()     输出成功/失败/跳过          │
│                              失败项显示官网+安装方式     │
└──────────────────────────────────────────────────────┘
```

**关键设计：先收集，后执行。** Phase 1 只做交互收集，不触碰系统；用户在 Phase 2 看到完整计划并确认后，Phase 3 才统一执行安装。

## 目录结构

```
oh-my-terminal/
├── bin/
│   └── oh-my-terminal.sh       # 入口脚本 (Plan→Review→Execute→Summary)
├── lib/
│   ├── ui.sh                   # UI 工具（颜色、提示、多选）
│   ├── logger.sh               # 日志（终端 + 文件）
│   ├── utils.sh                # 通用工具（JSON 解析、备份、结果追踪）
│   ├── system.sh               # 系统信息采集
│   └── tasks.sh                # 任务队列（收集→审查→执行）
├── modules/
│   ├── info.sh                 # 系统信息展示
│   ├── oh-my-zsh.sh            # oh-my-zsh: plan + exec_*
│   ├── terminals.sh            # 终端软件: plan + exec_*
│   ├── tmux.sh                 # tmux: plan + exec_*
│   └── fonts.sh                # 字体: exec_font
├── config/
│   ├── terminals.json          # 终端软件定义
│   ├── oh-my-zsh-plugins.json  # 插件定义
│   └── oh-my-zsh-themes.json   # 主题定义
├── configs/
│   ├── zshrc.template          # .zshrc 模板（占位符替换）
│   ├── p10k.zsh                # Powerlevel10k 配置
│   └── ghostty/
│       └── config              # Ghostty 配置
└── results/                    # 日志 & 备份输出
```

## 每个模块的两阶段结构

每个模块都有 `module_xxx_plan()` 和 `exec_xxx()` 函数：

| 模块 | Plan 函数 | Exec 函数 |
|------|----------|-----------|
| oh-my-zsh | `module_oh_my_zsh_plan()` | `exec_omz_install` / `exec_omz_plugin` / `exec_omz_theme` / `exec_omz_deploy` / `exec_omz_p10k` |
| terminals | `module_terminals_plan()` | `exec_terminal` / `exec_ghostty_config` |
| tmux | `module_tmux_plan()` | `exec_tmux` |
| fonts | (由 terminals plan 调用) | `exec_font` |

## 使用

```bash
cd oh-my-terminal
bash bin/oh-my-terminal.sh
```

## 自定义

### 添加终端软件

编辑 `config/terminals.json`：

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

## 依赖

- macOS / Linux
- python3（JSON 解析，macOS 自带）
- git（插件/主题安装）
- Homebrew（macOS 推荐包管理器）
