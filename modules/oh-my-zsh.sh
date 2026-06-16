#!/usr/bin/env bash
# modules/oh-my-zsh.sh - Step 1: oh-my-zsh check / install / configure
# Two-phase: module_oh_my_zsh_plan() collects tasks, exec_* functions execute

local ZSH_CUSTOM_OMZ="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

# ════════════════════════════════════════════════════════
#  Helpers
# ════════════════════════════════════════════════════════

_omz_install_core() {
    log_step "正在安装 oh-my-zsh ..."
    local url="https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh"
    if command_exists curl; then
        RUNZSH=no CHSH=no sh -c "$(curl -fsSL $url)" "" --unattended &>/dev/null
    elif command_exists wget; then
        RUNZSH=no CHSH=no sh -c "$(wget -qO- $url)" "" --unattended &>/dev/null
    else
        return 1
    fi
}

_omz_clone() {
    local repo="$1"
    local dest="$2"
    local name
    name=$(basename "$dest")

    if [[ -d "$dest" ]]; then
        log_skip "$name 已存在"
        return 0
    fi
    log_step "正在安装 $name ..."
    if git clone --depth 1 "$repo" "$dest" &>/dev/null; then
        return 0
    else
        return 1
    fi
}

_omz_generate_zshrc() {
    local target="$1"
    local theme_value="$2"
    local plugin_names="$3"
    local fpath_lines="$4"
    local extra_sources="$5"

    local template="$PROJECT_DIR/configs/zshrc.template"
    if [[ ! -f "$template" ]]; then
        log_error "zshrc 模板文件不存在: $template"
        return 1
    fi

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

# ════════════════════════════════════════════════════════
#  Phase 1: Plan — collect user choices, queue tasks
# ════════════════════════════════════════════════════════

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

module_oh_my_zsh_plan() {
    ui_title "oh-my-zsh 配置"

    local plugin_json="$PROJECT_DIR/config/oh-my-zsh-plugins.json"
    local theme_json="$PROJECT_DIR/config/oh-my-zsh-themes.json"
    local deploy_flag=false
    local plugin_ids_for_deploy=""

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

        if ! ui_confirm "是否使用 oh-my-terminal 配置覆盖当前配置？" "N"; then
            return
        fi
        # Already installed, no omz_install task needed
    else
        # ── Not installed ──
        log_warn "oh-my-zsh 未安装"
        ui_blank

        if ! ui_confirm "是否安装 oh-my-zsh？" "Y"; then
            return
        fi

        task_add "omz_install" "安装 oh-my-zsh"

        ui_blank
        if ! ui_confirm "是否安装 oh-my-terminal 推荐配置？" "Y"; then
            return
        fi
    fi

    # ── Multi-select plugins ──
    _omz_select_plugins
    local selected=("${MULTI_SELECT_RESULT[@]}")

    if [[ ${#selected[@]} -eq 0 ]]; then
        log_warn "未选择任何插件，将只部署主题配置"
    fi

    # ── Queue plugin tasks ──
    local pid
    for pid in "${selected[@]}"; do
        local pname=""
        local j
        for ((j = 0; j < $(json_len "$plugin_json"); j++)); do
            if [[ "$(json_field "$plugin_json" "$j" "id")" == "$pid" ]]; then
                pname=$(json_field "$plugin_json" "$j" "name")
                break
            fi
        done
        task_add "omz_plugin" "安装插件: ${pname}" "$pid"
        if [[ -n "$plugin_ids_for_deploy" ]]; then
            plugin_ids_for_deploy="${plugin_ids_for_deploy},${pid}"
        else
            plugin_ids_for_deploy="$pid"
        fi
    done

    # ── Queue theme tasks ──
    local theme_count i
    theme_count=$(json_len "$theme_json")
    for ((i = 0; i < theme_count; i++)); do
        local tid tname
        tid=$(json_field "$theme_json" "$i" "id")
        tname=$(json_field "$theme_json" "$i" "name")
        task_add "omz_theme" "安装主题: ${tname}" "$tid"
    done

    # ── Queue deploy tasks ──
    task_add "omz_deploy" "部署 .zshrc 配置" "$plugin_ids_for_deploy"
    task_add "omz_p10k"   "部署 p10k.zsh 配置"
}

# ════════════════════════════════════════════════════════
#  Phase 2: Exec — actual execution
# ════════════════════════════════════════════════════════

exec_omz_install() {
    local label="$1"
    if sys_omz_installed; then
        log_skip "$label 已安装"
        result_add "skip" "$label"
        return
    fi
    if _omz_install_core; then
        log_info "$label 成功"
        result_add "success" "$label"
    else
        log_error "$label 失败"
        result_add "fail" "$label" \
            "官网: https://ohmyz.sh\n  安装: sh -c \"\$(curl -fsSL https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh)\""
    fi
}

exec_omz_plugin() {
    local label="$1"
    local plugin_id="$2"
    local plugin_json="$PROJECT_DIR/config/oh-my-zsh-plugins.json"

    local repo=""
    local j
    for ((j = 0; j < $(json_len "$plugin_json"); j++)); do
        if [[ "$(json_field "$plugin_json" "$j" "id")" == "$plugin_id" ]]; then
            repo=$(json_field "$plugin_json" "$j" "repo")
            break
        fi
    done

    if [[ -z "$repo" ]]; then
        result_add "fail" "$label" "未找到插件定义: $plugin_id"
        return
    fi

    local dest="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/$plugin_id"
    if _omz_clone "$repo" "$dest"; then
        log_info "$label 成功"
        result_add "success" "$label"
    else
        result_add "fail" "$label" \
            "仓库: $repo\n  手动安装: git clone --depth 1 $repo $dest"
    fi
}

exec_omz_theme() {
    local label="$1"
    local theme_id="$2"
    local theme_json="$PROJECT_DIR/config/oh-my-zsh-themes.json"

    local repo=""
    local j
    for ((j = 0; j < $(json_len "$theme_json"); j++)); do
        if [[ "$(json_field "$theme_json" "$j" "id")" == "$theme_id" ]]; then
            repo=$(json_field "$theme_json" "$j" "repo")
            break
        fi
    done

    if [[ -z "$repo" ]]; then
        result_add "fail" "$label" "未找到主题定义: $theme_id"
        return
    fi

    local dest="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/$theme_id"
    if _omz_clone "$repo" "$dest"; then
        log_info "$label 成功"
        result_add "success" "$label"
    else
        result_add "fail" "$label" \
            "仓库: $repo\n  手动安装: git clone --depth 1 $repo $dest"
    fi
}

exec_omz_deploy() {
    local label="$1"
    local plugin_ids_str="$2"  # comma-separated

    local plugin_json="$PROJECT_DIR/config/oh-my-zsh-plugins.json"
    local theme_json="$PROJECT_DIR/config/oh-my-zsh-themes.json"

    # Get theme value
    local theme_value=""
    local theme_count
    theme_count=$(json_len "$theme_json")
    if [[ "$theme_count" -gt 0 ]]; then
        theme_value=$(json_field "$theme_json" "0" "zsh_theme_value")
    fi

    # Parse plugin ids, collect config fragments
    local in_plugins=()
    local fpath_parts=()
    local source_parts=()

    if [[ -n "$plugin_ids_str" ]]; then
        local pid
        IFS=',' read -ra plugin_ids <<< "$plugin_ids_str"
        for pid in "${plugin_ids[@]}"; do
            local j
            for ((j = 0; j < $(json_len "$plugin_json"); j++)); do
                if [[ "$(json_field "$plugin_json" "$j" "id")" == "$pid" ]]; then
                    local in_array fpath_line extra_src
                    in_array=$(json_field "$plugin_json" "$j" "in_plugins_array")
                    fpath_line=$(json_field "$plugin_json" "$j" "fpath_line")
                    extra_src=$(json_field "$plugin_json" "$j" "extra_source")

                    if [[ "$in_array" == "true" ]]; then
                        in_plugins+=("$pid")
                    fi
                    if [[ -n "$fpath_line" ]]; then
                        fpath_parts+=("$fpath_line")
                    fi
                    if [[ -n "$extra_src" ]]; then
                        source_parts+=("$extra_src")
                    fi
                    break
                fi
            done
        done
    fi

    local plugin_str
    plugin_str=$(echo "${in_plugins[@]}" | tr '\n' ' ')
    local fpath_str
    fpath_str=$(printf '%s\n' "${fpath_parts[@]}")
    local source_str
    source_str=$(printf '%s\n' "${source_parts[@]}")

    # Backup
    if [[ -f "$HOME/.zshrc" ]]; then
        local bak
        bak=$(backup_file "$HOME/.zshrc")
        log_info "已备份 .zshrc → $bak"
    fi

    _omz_generate_zshrc "$HOME/.zshrc" "$theme_value" "$plugin_str" "$fpath_str" "$source_str"
    if [[ $? -eq 0 ]]; then
        log_info "$label 成功"
        result_add "success" "$label"
    else
        result_add "fail" "$label" "模板处理失败"
    fi
}

exec_omz_p10k() {
    local label="$1"
    local src="$PROJECT_DIR/configs/p10k.zsh"

    if [[ ! -f "$src" ]]; then
        result_add "skip" "$label"
        return
    fi

    if [[ -f "$HOME/.p10k.zsh" ]]; then
        local bak
        bak=$(backup_file "$HOME/.p10k.zsh")
        log_info "已备份 .p10k.zsh → $bak"
    fi

    cp "$src" "$HOME/.p10k.zsh"
    log_info "$label 成功"
    result_add "success" "$label"
}
