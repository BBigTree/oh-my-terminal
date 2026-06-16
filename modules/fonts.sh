#!/usr/bin/env bash
# modules/fonts.sh - Nerd Font detection & installation
# Two-phase: fonts are queued during terminal Ghostty planning,
#            exec_font() does the actual install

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
    # Default: convert name to cask format
    echo "font-$(echo "$font_name" | tr '[:upper:]' '[:lower:]' | sed 's/ /-/g')"
}

# ════════════════════════════════════════════════════════
#  Phase 2: Exec
# ════════════════════════════════════════════════════════

exec_font() {
    local label="$1"
    local font_name="$2"

    if sys_font_installed "$font_name"; then
        log_skip "$label 已安装"
        result_add "skip" "$label"
        return
    fi

    local cask_name
    cask_name=$(_font_cask_name "$font_name")

    log_step "正在安装 ..."

    if [[ "$(sys_os)" == "darwin" ]] && sys_has_brew; then
        if brew install --cask "$cask_name" &>/dev/null; then
            log_info "$label 成功"
            result_add "success" "$label"
        else
            result_add "fail" "$label" \
                "官网: https://www.nerdfonts.com\n  手动安装: brew install --cask $cask_name"
        fi
    else
        result_add "fail" "$label" \
            "字体自动安装仅支持 macOS + Homebrew\n  官网: https://www.nerdfonts.com"
    fi
}
