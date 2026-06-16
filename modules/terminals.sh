#!/usr/bin/env bash
# modules/terminals.sh - Step 2: Terminal app detection & installation
# Two-phase: module_terminals_plan() collects tasks, exec_* functions execute

# ════════════════════════════════════════════════════════
#  Helpers
# ════════════════════════════════════════════════════════

_terminal_detect() {
    local json_file="$1"
    local idx="$2"
    local detect
    detect=$(json_field "$json_file" "$idx" "detect")
    if [[ -z "$detect" ]]; then
        return 1
    fi
    eval "$detect" &>/dev/null
}

_terminal_find_idx() {
    local json_file="$1"
    local target_id="$2"
    local i
    for ((i = 0; i < $(json_len "$json_file"); i++)); do
        if [[ "$(json_field "$json_file" "$i" "id")" == "$target_id" ]]; then
            echo "$i"
            return 0
        fi
    done
    echo ""
    return 1
}

# ════════════════════════════════════════════════════════
#  Phase 1: Plan — detect, multi-select, queue tasks
# ════════════════════════════════════════════════════════

_terminal_plan_ghostty() {
    local src_config="$PROJECT_DIR/configs/ghostty/config"
    if [[ ! -f "$src_config" ]]; then
        return
    fi

    if ! ui_confirm "是否安装 oh-my-terminal 的 Ghostty 配置？" "Y"; then
        return
    fi

    # Check required fonts
    local required_fonts=("MesloLGS NF" "JetBrainsMono Nerd Font")
    local missing_fonts=()

    local fn
    for fn in "${required_fonts[@]}"; do
        if sys_font_installed "$fn"; then
            log_skip "字体 $fn 已安装"
        else
            missing_fonts+=("$fn")
        fi
    done

    if [[ ${#missing_fonts[@]} -gt 0 ]]; then
        ui_blank
        echo -e "  ${DIM}Ghostty 配置需要以下字体:${RESET}"
        for fn in "${missing_fonts[@]}"; do
            echo -e "    • $fn"
        done
        ui_blank
        if ui_confirm "是否安装缺少的字体？" "Y"; then
            for fn in "${missing_fonts[@]}"; do
                task_add "font" "安装字体: $fn" "$fn"
            done
        fi
    fi

    task_add "ghostty_config" "部署 Ghostty 配置"
}

module_terminals_plan() {
    ui_title "终端软件"

    local json_file="$PROJECT_DIR/config/terminals.json"
    if [[ ! -f "$json_file" ]]; then
        log_warn "终端配置文件不存在: $json_file"
        return
    fi

    local total
    total=$(json_len "$json_file")
    if [[ "$total" -eq 0 ]]; then
        log_warn "终端配置列表为空"
        return
    fi

    OS=$(sys_os)

    # ── Detect installed vs not ──
    local not_installed_indices=()
    local display_items=()

    local i
    for ((i = 0; i < total; i++)); do
        local tid tname tdesc
        tid=$(json_field "$json_file" "$i" "id")
        tname=$(json_field "$json_file" "$i" "name")
        tdesc=$(json_field "$json_file" "$i" "description")

        if _terminal_detect "$json_file" "$i"; then
            local ver=""
            local ver_cmd
            ver_cmd=$(json_field "$json_file" "$i" "version_cmd")
            if [[ -n "$ver_cmd" ]]; then
                ver=$(eval "$ver_cmd" 2>/dev/null | head -1 || true)
            fi
            log_skip "$tname $( [[ -n "$ver" ]] && echo "($ver)" )"
        else
            not_installed_indices+=("$i")
            display_items+=("${tid}|${tname}|${tdesc}")
        fi
    done

    # ── All installed? ──
    if [[ ${#not_installed_indices[@]} -eq 0 ]]; then
        ui_blank
        log_info "所有终端软件均已安装，自动跳过"
        return
    fi

    # ── Multi-select ──
    ui_blank
    ui_multi_select "请选择要安装的终端软件:" "${display_items[@]}"

    # ── Queue tasks ──
    local selected_id
    for selected_id in "${MULTI_SELECT_RESULT[@]}"; do
        local idx
        idx=$(_terminal_find_idx "$json_file" "$selected_id")
        if [[ -z "$idx" ]]; then
            continue
        fi
        local tname
        tname=$(json_field "$json_file" "$idx" "name")
        task_add "terminal" "安装终端: $tname" "$selected_id"

        # Special: Ghostty config
        if [[ "$selected_id" == "ghostty" ]]; then
            ui_blank
            _terminal_plan_ghostty
            ui_blank
        fi
    done
}

# ════════════════════════════════════════════════════════
#  Phase 2: Exec — actual execution
# ════════════════════════════════════════════════════════

exec_terminal() {
    local label="$1"
    local terminal_id="$2"
    local json_file="$PROJECT_DIR/config/terminals.json"

    local idx
    idx=$(_terminal_find_idx "$json_file" "$terminal_id")
    if [[ -z "$idx" ]]; then
        result_add "fail" "$label" "未找到终端定义: $terminal_id"
        return
    fi

    # Already installed?
    if _terminal_detect "$json_file" "$idx"; then
        log_skip "$label 已安装"
        result_add "skip" "$label"
        return
    fi

    local install_cmd
    install_cmd=$(json_install_cmd "$json_file" "$idx")
    if [[ -z "$install_cmd" ]]; then
        result_add "fail" "$label" "当前系统 (${OS}) 不支持自动安装"
        return
    fi

    log_step "正在安装 ..."
    if eval "$install_cmd" &>/dev/null; then
        log_info "$label 成功"
        result_add "success" "$label"
    else
        local homepage
        homepage=$(json_field "$json_file" "$idx" "homepage")
        result_add "fail" "$label" \
            "官网: ${homepage}\n  手动安装: ${install_cmd}"
    fi
}

exec_ghostty_config() {
    local label="$1"
    local ghostty_dir="$HOME/.config/ghostty"
    local src_config="$PROJECT_DIR/configs/ghostty/config"

    if [[ ! -f "$src_config" ]]; then
        result_add "skip" "$label"
        return
    fi

    mkdir -p "$ghostty_dir"
    if [[ -f "$ghostty_dir/config" ]]; then
        local bak
        bak=$(backup_file "$ghostty_dir/config")
        log_info "已备份 Ghostty config → $bak"
    fi

    cp "$src_config" "$ghostty_dir/config"
    log_info "$label 成功"
    result_add "success" "$label"
}
