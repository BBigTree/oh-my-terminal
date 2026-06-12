#!/usr/bin/env bash
# lib/logger.sh - Dual-channel logging (terminal + file)

LOG_FILE=""

log_init() {
    local log_dir="$PROJECT_DIR/results"
    mkdir -p "$log_dir"
    LOG_FILE="$log_dir/install_$(date +%Y%m%d_%H%M%S).log"
    : > "$LOG_FILE"
}

_log_write() {
    local level="$1"
    local msg="$2"
    local ts
    ts=$(date "+%Y-%m-%d %H:%M:%S")
    echo "[$ts] [$level] $msg" >> "$LOG_FILE"
}

log_info() {
    local msg="$1"
    echo -e "    ${GREEN}${ICON_OK} ${msg}${RESET}"
    _log_write "INFO" "$msg"
}

log_warn() {
    local msg="$1"
    echo -e "    ${YELLOW}${ICON_WARN} ${msg}${RESET}"
    _log_write "WARN" "$msg"
}

log_error() {
    local msg="$1"
    echo -e "    ${RED}${ICON_FAIL} ${msg}${RESET}"
    _log_write "ERROR" "$msg"
}

log_skip() {
    local msg="$1"
    echo -e "    ${DIM}${ICON_SKIP} ${msg}${RESET}"
    _log_write "SKIP" "$msg"
}

log_step() {
    local msg="$1"
    echo -e "  ${BLUE}${ICON_ARROW} ${msg}${RESET}"
    _log_write "STEP" "$msg"
}
