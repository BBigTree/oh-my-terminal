#!/usr/bin/env bash
# modules/fonts.sh - Nerd Font detection & installation

# Font cask name mapping (font name → brew cask name)
declare -a FONT_CASK_MAP
FONT_CASK_MAP=(
    "MesloLGS NF|font-meslo-lg-nerd-font"
    "JetBrainsMono Nerd Font|font-jetbrains-mono-nerd-font"
    "FiraCode Nerd Font|font-fira-code-nerd-font"
    "Hack Nerd Font|font-hack-nerd-font"
    "SourceCodePro Nerd Font|font-source-code-pro-nerd-font"
)

_font_cask_name() {
    local font_name="$1"
    local entry
    for entry in "${FONT_CASK_MAP[@]}"; do
        IFS='|' read -r fn cask <<< "$entry"
        if [[ "$fn" == "$font_name" ]]; then
            echo "$cask"
            return 0
        fi
    done
    # Default: try converting name to cask format
    echo "font-$(echo "$font_name" | tr '[:upper:]' '[:lower:]' | sed 's/ /-/g')"
}

_font_install_one() {
    local font_name="$1"
    local cask_name
    cask_name=$(_font_cask_name "$font_name")

    if sys_font_installed "$font_name"; then
        log_skip "字体 $font_name 已安装"
        return 0
    fi

    log_step "正在安装字体 $font_name ..."

    if [[ "$(sys_os)" == "darwin" ]] && sys_has_brew; then
        if brew install --cask "$cask_name" &>/dev/null; then
            log_info "字体 $font_name 安装成功"
            return 0
        else
            log_error "字体 $font_name 安装失败"
            return 1
        fi
    else
        log_warn "字体自动安装仅支持 macOS + Homebrew"
        return 1
    fi
}

# Can be called with explicit font list: module_fonts_run "Font1" "Font2" ...
# Or with no args to run interactively
module_fonts_run() {
    local fonts=("$@")

    if [[ ${#fonts[@]} -eq 0 ]]; then
        ui_title "字体"
        # Interactive: show all available fonts and let user select
        local items=()
        local entry
        for entry in "${FONT_CASK_MAP[@]}"; do
            IFS='|' read -r fn cask <<< "$entry"
            local status="未安装"
            if sys_font_installed "$fn"; then
                status="已安装"
            fi
            items+=("${fn}|${fn}|${status}")
        done
        ui_multi_select "请选择要安装的 Nerd Font 字体:" "${items[@]}"
        fonts=("${MULTI_SELECT_RESULT[@]}")
    fi

    for fn in "${fonts[@]}"; do
        if _font_install_one "$fn"; then
            result_add "success" "字体 $fn"
        else
            local cask
            cask=$(_font_cask_name "$fn")
            result_add "fail" "字体 $fn" "官网: https://www.nerdfonts.com\n  手动安装: brew install --cask $cask"
        fi
    done
}
