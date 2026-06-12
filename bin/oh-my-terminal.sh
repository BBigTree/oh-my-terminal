#!/usr/bin/env bash
# oh-my-terminal - 终端环境一键配置工具
# Usage: bash bin/oh-my-terminal.sh

set -uo pipefail

# ── Resolve paths ───────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# ── Global state ────────────────────────────────────────
RESULT_ITEMS=()
MULTI_SELECT_RESULT=()
OS=""

# ── Source libraries ────────────────────────────────────
source "$PROJECT_DIR/lib/ui.sh"
source "$PROJECT_DIR/lib/logger.sh"
source "$PROJECT_DIR/lib/utils.sh"
source "$PROJECT_DIR/lib/system.sh"

# ── Source modules ──────────────────────────────────────
source "$PROJECT_DIR/modules/info.sh"
source "$PROJECT_DIR/modules/oh-my-zsh.sh"
source "$PROJECT_DIR/modules/terminals.sh"
source "$PROJECT_DIR/modules/tmux.sh"
source "$PROJECT_DIR/modules/fonts.sh"

# ── Init logger ─────────────────────────────────────────
log_init

# ── Welcome ─────────────────────────────────────────────
clear
ui_title "oh-my-terminal 终端环境配置工具"
echo -e "  ${DIM}v1.0.0 | $(date '+%Y-%m-%d %H:%M:%S')${RESET}"
echo -e "  ${DIM}配置目录: $PROJECT_DIR${RESET}"
echo ""

# ── Step 0: System info ────────────────────────────────
module_info_run

# ── Step 1: oh-my-zsh ──────────────────────────────────
module_oh_my_zsh_run

# ── Step 2: Terminal apps ──────────────────────────────
module_terminals_run

# ── Step 3: tmux ───────────────────────────────────────
module_tmux_run

# ── Summary ────────────────────────────────────────────
result_print_summary

echo ""
echo -e "  ${DIM}日志文件: $LOG_FILE${RESET}"
echo -e "  ${DIM}配置文件: $PROJECT_DIR/config/${RESET}"
echo ""
