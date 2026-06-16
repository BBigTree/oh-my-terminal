#!/usr/bin/env bash
# oh-my-terminal - 终端环境一键配置工具
# Usage: bash bin/oh-my-terminal.sh
#
# Flow: Plan (收集选择) → Review (审查计划) → Execute (统一执行) → Summary (结果汇总)

set -uo pipefail

# ── Resolve paths ───────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# ── Global state ────────────────────────────────────────
RESULT_ITEMS=()
MULTI_SELECT_RESULT=()
TASKS=()
OS=""

# ── Source libraries ────────────────────────────────────
source "$PROJECT_DIR/lib/ui.sh"
source "$PROJECT_DIR/lib/logger.sh"
source "$PROJECT_DIR/lib/utils.sh"
source "$PROJECT_DIR/lib/system.sh"
source "$PROJECT_DIR/lib/tasks.sh"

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

# ════════════════════════════════════════════════════════
#  Phase 1: Plan — 收集用户选择，不执行任何安装
# ════════════════════════════════════════════════════════

echo -e "  ${CYAN}${BOLD}Phase 1: 收集配置选择${RESET}"
echo ""

module_info_run
module_oh_my_zsh_plan
module_terminals_plan
module_tmux_plan

# ════════════════════════════════════════════════════════
#  Phase 2: Review — 展示计划，等待确认
# ════════════════════════════════════════════════════════

echo ""
echo -e "  ${CYAN}${BOLD}Phase 2: 确认执行计划${RESET}"

task_print_plan

if [[ ${#TASKS[@]} -eq 0 ]]; then
    echo ""
    echo -e "  ${DIM}没有需要执行的操作${RESET}"
    echo ""
    exit 0
fi

echo ""
if ! ui_confirm "确认执行以上 $(task_count) 项操作？" "Y"; then
    echo ""
    echo -e "  ${DIM}已取消，退出${RESET}"
    echo ""
    exit 0
fi

# ════════════════════════════════════════════════════════
#  Phase 3: Execute — 统一执行所有安装
# ════════════════════════════════════════════════════════

echo ""
echo -e "  ${CYAN}${BOLD}Phase 3: 开始执行${RESET}"

task_execute_all

# ════════════════════════════════════════════════════════
#  Phase 4: Summary — 结果汇总
# ════════════════════════════════════════════════════════

result_print_summary

echo ""
echo -e "  ${DIM}日志文件: $LOG_FILE${RESET}"
echo -e "  ${DIM}配置文件: $PROJECT_DIR/config/${RESET}"
echo ""
