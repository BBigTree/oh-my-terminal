#!/usr/bin/env bash
# modules/oh-my-zsh.sh - Step 1: oh-my-zsh check / install / configure

# ── Install oh-my-zsh ──────────────────────────────────
_omz_install() {
    log_step "正在安装 oh-my-zsh ..."
    local url="https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh"
    if command_exists curl; then
        RUNZSH=no CHSH=no sh -c "$(curl -fsSL $url)" "" --unattended 2>&1 | _omz_install_log
    elif command_exists wget; then
        RUNZSH=no CHSH=no sh -c "$(wget -qO- $url)" "" --unattended 2>&1 | _omz_install_log
    else
        return 1
    fi
}

_omz_install_log() {
    local line
    while IFS= read -r line; do
        # suppress noisy output, only capture important lines
        _log_write "INSTALL" "$line"
    done
}

# ── Install a single plugin ────────────────────────────
_omz_install_plugin() {
    local repo="$1"
    local dest="$2"  # full destination path
    local name
    name=$(basename "$dest")

    if [[ -d "$dest" ]]; then
        log_skip "插件 $name 已存在"
        return 0
    fi

    log_step "安装插件 $name ..."
    if git clone --depth 1 "$repo" "$dest" &>/dev/null; then
        log_info "插件 $name 安装成功"
        return 0
    else
        log_error "插件 $name 安装失败"
        return 1
    fi
}

# ── Install a single theme ─────────────────────────────
_omz_install_theme() {
    local repo="$1"
    local dest="$2"
    local name
    name=$(basename "$dest")

    if [[ -d "$dest" ]]; then
        log_skip "主题 $name 已存在"
        return 0
    fi

    log_step "安装主题 $name ..."
    if git clone --depth 1 "$repo" "$dest" &>/dev/null; then
        log_info "主题 $name 安装成功"
        return 0
    else
        log_error "主题 $name 安装失败"
        return 1
    fi
}

# ── Generate .zshrc from template ─────────────────────
_omz_generate_zshrc() {
    local target="$1"
    local theme_value="$2"
    local plugin_names="$3"      # space separated, excluding 'git'
    local fpath_lines="$4"
    local extra_sources="$5"

    local template="$PROJECT_DIR/configs/zshrc.template"
    if [[ ! -f "$template" ]]; then
        log_error "zshrc 模板文件不存在: $template"
        return 1
    fi

    # Build the file
    {
        while IFS= read -r line; do
            case "$line" in
                '{{ZSH_THEME}}')
                    echo "ZSH_THEME=\"${theme_value}\""
                    ;;
                '{{PLUGINS}}')
                    if [[ -n "$plugin_names" ]]; then
                        echo "plugins=(git ${plugin_names})"
                    else
                        echo "plugins=(git)"
                    fi
                    ;;
                '{{FPATH_LINES}}')
                    if [[ -n "$fpath_lines" ]]; then
                        echo ""
                        echo "$fpath_lines"
                    fi
                    ;;
                '{{EXTRA_SOURCES}}')
                    if [[ -n "$extra_sources" ]]; then
                        echo ""
                        echo "$extra_sources"
                    fi
                    ;;
                *)
                    echo "$line"
                    ;;
            esac
        done < "$template"
    } > "$target"
}

# ── Deploy config ──────────────────────────────────────
_omz_deploy_config() {
    local selected_plugins=("$@")  # array of plugin ids

    local ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

    # ── Parse plugin definitions from JSON ──
    local plugin_json="$PROJECT_DIR/config/oh-my-zsh-plugins.json"
    local theme_json="$PROJECT_DIR/config/oh-my-zsh-themes.json"

    # ── Themes (always install configured themes) ──
    local theme_count
    theme_count=$(json_len "$theme_json")
    local theme_value=""
    local i
    for ((i = 0; i < theme_count; i++)); do
        local tid tname trepo
        tid=$(json_field "$theme_json" "$i" "id")
        tname=$(json_field "$theme_json" "$i" "name")
        trepo=$(json_field "$theme_json" "$i" "repo")
        theme_value=$(json_field "$theme_json" "$i" "zsh_theme_value")

        if ! _omz_install_theme "$trepo" "$ZSH_CUSTOM/themes/$tid"; then
            result_add "fail" "主题 $tname" "仓库: $trepo\n  手动安装: git clone --depth 1 $trepo $ZSH_CUSTOM/themes/$tid"
        else
            result_add "success" "主题 $tname"
        fi
    done

    # ── Plugins ──
    local in_plugins=()     # names for plugins=() array
    local fpath_parts=()    # fpath lines
    local source_parts=()   # extra source lines

    for pid in "${selected_plugins[@]}"; do
        # find matching plugin in JSON
        local j name repo fpath_line extra_src in_array
        for ((j = 0; j < $(json_len "$plugin_json"); j++)); do
            local jid
            jid=$(json_field "$plugin_json" "$j" "id")
            if [[ "$jid" == "$pid" ]]; then
                name=$(json_field "$plugin_json" "$j" "name")
                repo=$(json_field "$plugin_json" "$j" "repo")
                fpath_line=$(json_field "$plugin_json" "$j" "fpath_line")
                extra_src=$(json_field "$plugin_json" "$j" "extra_source")
                in_array=$(json_field "$plugin_json" "$j" "in_plugins_array")

                # Install the plugin
                if ! _omz_install_plugin "$repo" "$ZSH_CUSTOM/plugins/$pid"; then
                    result_add "fail" "插件 $name" "仓库: $repo\n  手动安装: git clone --depth 1 $repo $ZSH_CUSTOM/plugins/$pid"
                    continue
                fi

                # Collect configuration fragments
                if [[ "$in_array" == "true" ]]; then
                    in_plugins+=("$pid")
                fi
                if [[ -n "$fpath_line" ]]; then
                    fpath_parts+=("$fpath_line")
                fi
                if [[ -n "$extra_src" ]]; then
                    source_parts+=("$extra_src")
                fi

                result_add "success" "插件 $name"
                break
            fi
        done
    done

    # ── Generate .zshrc ──
    local plugin_str
    plugin_str=$(echo "${in_plugins[@]}" | tr '\n' ' ')
    local fpath_str
    fpath_str=$(printf '%s\n' "${fpath_parts[@]}")
    local source_str
    source_str=$(printf '%s\n' "${source_parts[@]}")

    # Backup existing .zshrc
    if [[ -f "$HOME/.zshrc" ]]; then
        local bak
        bak=$(backup_file "$HOME/.zshrc")
        log_info "已备份 .zshrc → $bak"
    fi

    _omz_generate_zshrc "$HOME/.zshrc" "$theme_value" "$plugin_str" "$fpath_str" "$source_str"
    if [[ $? -eq 0 ]]; then
        log_info ".zshrc 已生成"
    else
        result_add "fail" ".zshrc 生成" "模板处理失败"
        return
    fi

    # ── Deploy p10k.zsh ──
    if [[ -f "$PROJECT_DIR/configs/p10k.zsh" ]]; then
        if [[ -f "$HOME/.p10k.zsh" ]]; then
            local bak2
            bak2=$(backup_file "$HOME/.p10k.zsh")
            log_info "已备份 .p10k.zsh → $bak2"
        fi
        cp "$PROJECT_DIR/configs/p10k.zsh" "$HOME/.p10k.zsh"
        log_info ".p10k.zsh 已部署"
    fi
}

# ── Multi-select plugins from JSON ─────────────────────
_omz_select_plugins() {
    local plugin_json="$PROJECT_DIR/config/oh-my-zsh-plugins.json"
    local count
    count=$(json_len "$plugin_json")
    if [[ "$count" -eq 0 ]]; then
        MULTI_SELECT_RESULT=()
        return
    fi

    local items=()
    local i
    for ((i = 0; i < count; i++)); do
        local pid pname pdesc
        pid=$(json_field "$plugin_json" "$i" "id")
        pname=$(json_field "$plugin_json" "$i" "name")
        pdesc=$(json_field "$plugin_json" "$i" "description")
        items+=("${pid}|${pname}|${pdesc}")
    done

    ui_multi_select "请选择要安装的 oh-my-zsh 插件:" "${items[@]}"
}

# ── Main entry ─────────────────────────────────────────
module_oh_my_zsh_run() {
    ui_title "oh-my-zsh 配置"

    local ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    local plugin_json="$PROJECT_DIR/config/oh-my-zsh-plugins.json"

    if sys_omz_installed; then
        # ── Already installed ──
        log_info "oh-my-zsh 已安装"
        ui_blank
        ui_kv "安装路径"   "$HOME/.oh-my-zsh"
        ui_kv "主题"       "$(sys_omz_theme)"
        ui_kv "plugins"    "$(sys_omz_plugins)"
        local cp
        cp=$(sys_omz_custom_plugins)
        if [[ -n "$cp" ]]; then
            ui_kv "自定义插件" "$cp"
        fi
        ui_blank

        if ! ui_confirm "是否使用 oh-my-terminal 配置覆盖当前 oh-my-zsh 配置？" "N"; then
            result_add "skip" "oh-my-zsh 配置"
            return
        fi

        # Multi-select plugins
        _omz_select_plugins
        local selected=("${MULTI_SELECT_RESULT[@]}")
        if [[ ${#selected[@]} -eq 0 ]]; then
            log_warn "未选择任何插件，将只部署主题配置"
        fi

        # Deploy
        _omz_deploy_config "${selected[@]}"

    else
        # ── Not installed ──
        log_warn "oh-my-zsh 未安装"
        ui_blank

        if ! ui_confirm "是否安装 oh-my-zsh？" "Y"; then
            result_add "skip" "oh-my-zsh" "https://ohmyz.sh | sh -c \"\$(curl -fsSL https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh)\""
            return
        fi

        if _omz_install; then
            result_add "success" "oh-my-zsh 安装"
            log_info "oh-my-zsh 安装成功"
        else
            result_add "fail" "oh-my-zsh 安装" "官网: https://ohmyz.sh\n  安装: sh -c \"\$(curl -fsSL https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh)\""
            return
        fi

        ui_blank
        if ui_confirm "是否安装 oh-my-terminal 推荐配置？" "Y"; then
            _omz_select_plugins
            _omz_deploy_config "${MULTI_SELECT_RESULT[@]}"
        else
            result_add "skip" "oh-my-zsh 配置部署"
        fi
    fi
}
