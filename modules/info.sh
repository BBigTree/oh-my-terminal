#!/usr/bin/env bash
# modules/info.sh - Step 0: Display system & terminal information

module_info_run() {
    ui_title "系统环境信息"
    sys_print_info
    echo ""
    log_step "系统信息检测完成"
    ui_blank
}
