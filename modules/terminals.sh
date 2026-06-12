#!/usr/bin/env bash
# modules/terminals.sh - Step 2: Terminal app detection & installation

# ── Check if a terminal app is installed ────────────────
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

# ── Install a terminal app ─────────────────────────────
_terminal_install() {
    local json_file="$1"
    local idx="$2"
    local name
    name=$(json_field "$json_file" "$idx" "name")
    local install_cmd
    install_cmd=$(json_install_cmd "$json_file" "$idx")

    if [[ -z "$install_cmd" ]]; then
        log_warn "$name: 当前系统 (${OS}) 暂不支持自动安装"
        return 1
    fi

    log_step "正在安装 $name ..."
    if eval "$install_cmd" &>/dev/null; then
        log_info "$name 安装成功"
        return 0
    else
        log_error "$name 安装失败"
        return 1
    fi
}

# ── Ghostty-specific config ────────────────────────────
_terminal_ghostty_config() {
    local ghostty_dir="$HOME/.config/ghostty"
    local src_config="$PROJECT_DIR/configs/ghostty/config"
    local required_fonts
    required_fonts=("MesloLGS NF" "JetBrainsMono Nerd Font")

    if [[ ! -f "$src_config" ]]; then
        log_warn "Ghostty 配置文件不存在，跳过"
        return
    fi

    if ui_confirm "是否安装 oh-my-terminal 的 Ghostty 配置？" "Y"; then
        # Install required fonts first
        ui_subtitle "Ghostty 所需字体"
        local font_list=""
        for fn in "${required_fonts[@]}"; do
            if sys_font_installed "$fn"; then
                log_skip "字体 $fn 已安装"
            else
                font_list="$font_list\n  • $fn"
            fi
        done

        if [[ -n "$font_list" ]]; then
            echo -e "  需要安装以下字体:${font_list}"
            ui_blank
            if ui_confirm "是否安装缺少的字体？" "Y"; then
                # Source fonts module
                source "$PROJECT_DIR/modules/fonts.sh"
                module_fonts_run "${required_fonts[@]}"
            fi
        fi

        # Deploy config
        mkdir -p "$ghostty_dir"
        if [[ -f "$ghostty_dir/config" ]]; then
            local bak
            bak=$(backup_file "$ghostty_dir/config")
            log_info "已备份 Ghostty config → $bak"
        fi
        cp "$src_config" "$ghostty_dir/config"
        log_info "Ghostty 配置已部署"
        result_add "success" "Ghostty 配置"
    else
        result_add "skip" "Ghostty 配置"
    fi
}

# ── Main entry ─────────────────────────────────────────
module_terminals_run() {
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

    # ── Check which are installed ──
    local installed_count=0
    local not_installed=()  # indices
    local display_items=()  # for multi-select

    local i
    for ((i = 0; i < total; i++)); do
        local tid tname tdesc
        tid=$(json_field "$json_file" "$i" "id")
        tname=$(json_field "$json_file" "$i" "name")
        tdesc=$(json_field "$json_file" "$i" "description")

        if _terminal_detect "$json_file" "$i"; then
            # Try to get version
            local ver=""
            local ver_cmd
            ver_cmd=$(json_field "$json_file" "$i" "version_cmd")
            if [[ -n "$ver_cmd" ]]; then
                ver=$(eval "$ver_cmd" 2>/dev/null | head -1 || true)
            fi
            log_skip "$tname $( [[ -n "$ver" ]] && echo "($ver)" )"
            ((installed_count++)) || true
        else
            local install_cmd
            install_cmd=$(json_install_cmd "$json_file" "$i")
            local install_hint=""
            if [[ -n "$install_cmd" ]]; then
                install_hint="安装: $install_cmd"
            fi
            not_installed+=("$i")
            display_items+=("${tid}|${tname}|${tdesc}")
        fi
    done

    # ── All installed? ──
    if [[ ${#not_installed[@]} -eq 0 ]]; then
        ui_blank
        log_info "所有检测的终端软件均已安装，自动跳过"
        return
    fi

    # ── Multi-select ──
    ui_blank
    ui_multi_select "请选择要安装的终端软件:" "${display_items[@]}"

    if [[ ${#MULTI_SELECT_RESULT[@]} -eq 0 ]]; then
        result_add "skip" "终端软件安装"
        return
    fi

    # ── Install selected ──
    for selected_id in "${MULTI_SELECT_RESULT[@]}"; do
        # Find matching index
        for idx in "${not_installed[@]}"; do
            local tid
            tid=$(json_field "$json_file" "$idx" "id")
            if [[ "$tid" == "$selected_id" ]]; then
                local tname
                tname=$(json_field "$json_file" "$idx" "name")

                if _terminal_install "$json_file" "$idx"; then
                    result_add "success" "$tname"

                    # Special handling for Ghostty
                    if [[ "$tid" == "ghostty" ]]; then
                        ui_blank
                        _terminal_ghostty_config
                    fi
                else
                    local homepage install_cmd
                    homepage=$(json_field "$json_file" "$idx" "homepage")
                    install_cmd=$(json_install_cmd "$json_file" "$idx")
                    result_add "fail" "$tname" "官网: ${homepage}\n  手动安装: ${install_cmd}"
                fi
                break
            fi
        done
    done
}
