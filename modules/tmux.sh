#!/usr/bin/env bash
# modules/tmux.sh - Step 3: tmux detection & installation
# Two-phase: module_tmux_plan() collects tasks, exec_tmux() executes

# ════════════════════════════════════════════════════════
#  Phase 1: Plan
# ════════════════════════════════════════════════════════

module_tmux_plan() {
    ui_title "tmux"

    if command_exists tmux; then
        local ver
        ver=$(sys_tmux_version)
        log_skip "tmux 已安装 ($ver)"
        return
    fi

    log_warn "tmux 未安装"
    ui_blank

    # Show available version
    local os_name
    os_name=$(sys_os)
    if [[ "$os_name" == "darwin" ]] && sys_has_brew; then
        local info
        info=$(brew info tmux 2>/dev/null | head -1) || true
        if [[ -n "$info" ]]; then
            echo -e "    ${DIM}可用版本: $info${RESET}"
        fi
    fi

    if ui_confirm "是否安装 tmux？" "Y"; then
        task_add "tmux" "安装 tmux"
    fi
}

# ════════════════════════════════════════════════════════
#  Phase 2: Exec
# ════════════════════════════════════════════════════════

exec_tmux() {
    local label="$1"

    if command_exists tmux; then
        local ver
        ver=$(sys_tmux_version)
        log_skip "$label 已安装 ($ver)"
        result_add "skip" "$label ($ver)"
        return
    fi

    local os_name
    os_name=$(sys_os)
    local install_cmd=""

    if [[ "$os_name" == "darwin" ]] && sys_has_brew; then
        install_cmd="brew install tmux"
    elif [[ "$os_name" == "linux" ]]; then
        if command_exists apt-get; then
            install_cmd="sudo apt-get install -y tmux"
        elif command_exists dnf; then
            install_cmd="sudo dnf install -y tmux"
        elif command_exists pacman; then
            install_cmd="sudo pacman -S --noconfirm tmux"
        fi
    fi

    if [[ -z "$install_cmd" ]]; then
        result_add "fail" "$label" \
            "官网: https://github.com/tmux/tmux\n  未找到适合当前系统的安装方式"
        return
    fi

    log_step "正在安装 ..."
    if eval "$install_cmd" &>/dev/null; then
        local ver
        ver=$(sys_tmux_version)
        log_info "$label 成功 ($ver)"
        result_add "success" "$label ($ver)"
    else
        result_add "fail" "$label" \
            "官网: https://github.com/tmux/tmux\n  手动安装: $install_cmd"
    fi
}
