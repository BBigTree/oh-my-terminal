#!/usr/bin/env bash
# modules/tmux.sh - Step 3: tmux detection & installation

module_tmux_run() {
    ui_title "tmux"

    if command_exists tmux; then
        local ver
        ver=$(sys_tmux_version)
        log_skip "tmux 已安装 ($ver)"
        result_add "skip" "tmux ($ver)"
        return
    fi

    log_warn "tmux 未安装"
    ui_blank

    # Show available version
    local os_name
    os_name=$(sys_os)
    local install_cmd=""
    local latest_info=""

    if [[ "$os_name" == "darwin" ]] && sys_has_brew; then
        install_cmd="brew install tmux"
        # Try to get the latest version info from brew info
        local info
        info=$(brew info tmux 2>/dev/null | head -2) || true
        if [[ -n "$info" ]]; then
            latest_info=$(echo "$info" | head -1)
        fi
    elif [[ "$os_name" == "linux" ]]; then
        if command_exists apt-get; then
            install_cmd="sudo apt-get install -y tmux"
        elif command_exists dnf; then
            install_cmd="sudo dnf install -y tmux"
        elif command_exists pacman; then
            install_cmd="sudo pacman -S --noconfirm tmux"
        fi
    fi

    if [[ -n "$latest_info" ]]; then
        echo -e "    ${DIM}可用版本: $latest_info${RESET}"
    fi

    if ! ui_confirm "是否安装 tmux？" "Y"; then
        result_add "skip" "tmux" "官网: https://github.com/tmux/tmux"
        return
    fi

    if [[ -z "$install_cmd" ]]; then
        result_add "fail" "tmux" "官网: https://github.com/tmux/tmux\n  未找到适合当前系统的包管理器"
        log_error "未找到适合的安装方式"
        return
    fi

    log_step "正在安装 tmux ..."
    if eval "$install_cmd" &>/dev/null; then
        local ver
        ver=$(sys_tmux_version)
        log_info "tmux 安装成功 ($ver)"
        result_add "success" "tmux ($ver)"
    else
        result_add "fail" "tmux" "官网: https://github.com/tmux/tmux\n  macOS: $install_cmd\n  Linux: apt install tmux / dnf install tmux"
    fi
}
