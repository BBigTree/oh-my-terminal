#!/usr/bin/env bash
# lib/tasks.sh - Task queue: collect plan, review, execute

TASKS=()
# Task entry format: "EXEC_TYPE|DISPLAY_LABEL|PARAMS"
# EXEC_TYPE dispatches to exec_* functions in modules

task_add() {
    local type="$1"
    local label="$2"
    local params="${3:-}"
    TASKS+=("${type}|${label}|${params}")
}

task_count() {
    echo "${#TASKS[@]}"
}

task_print_plan() {
    ui_title "执行计划"
    if [[ ${#TASKS[@]} -eq 0 ]]; then
        echo -e "    ${DIM}没有待执行的操作${RESET}"
        return
    fi
    local i=1
    for task in "${TASKS[@]}"; do
        IFS='|' read -r type label params <<< "$task"
        echo -e "    ${CYAN}${i}.${RESET} ${label}"
        ((i++)) || true
    done
}

task_execute_all() {
    local total=${#TASKS[@]}
    local current=0

    for task in "${TASKS[@]}"; do
        IFS='|' read -r type label params <<< "$task"
        ((current++)) || true

        echo ""
        echo -e "  ${BLUE}${BOLD}[${current}/${total}] ${label}${RESET}"

        case "$type" in
            omz_install)    exec_omz_install    "$label" ;;
            omz_plugin)     exec_omz_plugin     "$label" "$params" ;;
            omz_theme)      exec_omz_theme      "$label" "$params" ;;
            omz_deploy)     exec_omz_deploy     "$label" "$params" ;;
            omz_p10k)       exec_omz_p10k       "$label" ;;
            terminal)       exec_terminal       "$label" "$params" ;;
            ghostty_config) exec_ghostty_config "$label" ;;
            font)           exec_font           "$label" "$params" ;;
            tmux)           exec_tmux           "$label" ;;
            *)
                log_error "未知任务类型: $type"
                result_add "fail" "$label" "未知任务类型: $type"
                ;;
        esac
    done
}
