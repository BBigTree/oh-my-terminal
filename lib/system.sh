#!/usr/bin/env bash
# lib/system.sh - System information collection

# ── OS & architecture ───────────────────────────────────

sys_os() {
    local kernel
    kernel=$(uname -s | tr '[:upper:]' '[:lower:]')
    echo "$kernel"
}

sys_arch() {
    uname -m
}

sys_os_display() {
    if [[ "$(sys_os)" == "darwin" ]]; then
        sw_vers -productVersion 2>/dev/null | xargs -I{} echo "macOS {}"
    elif [[ "$(sys_os)" == "linux" ]]; then
        if [[ -f /etc/os-release ]]; then
            . /etc/os-release
            echo "$PRETTY_NAME"
        else
            echo "Linux"
        fi
    else
        uname -s
    fi
}

# ── Shell ───────────────────────────────────────────────

sys_shell() {
    basename "$SHELL"
}

sys_zsh_version() {
    if command_exists zsh; then
        get_version zsh --version
    else
        echo "未安装"
    fi
}

sys_bash_version() {
    get_version bash --version
}

# ── Terminal emulator ───────────────────────────────────

sys_terminal() {
    # Try common env vars
    if [[ -n "$TERM_PROGRAM" ]]; then
        echo "$TERM_PROGRAM"
    elif [[ -n "$TERMINAL_NAME" ]]; then
        echo "$TERMINAL_NAME"
    elif [[ -n "$GHOSTTY_RESOURCES_DIR" ]]; then
        echo "Ghostty"
    elif [[ -n "$ALACRITTY_WINDOW_ID" ]]; then
        echo "Alacritty"
    elif [[ -n "$KITTY_WINDOW_ID" ]]; then
        echo "Kitty"
    elif [[ -n "$WARP_HONOR_PS1" ]]; then
        echo "Warp"
    else
        echo "${TERM:-unknown}"
    fi
}

# ── Package manager ─────────────────────────────────────

sys_has_brew() {
    command_exists brew
}

sys_brew_version() {
    if sys_has_brew; then
        get_version brew --version
    else
        echo "未安装"
    fi
}

# ── tmux ────────────────────────────────────────────────

sys_tmux_version() {
    if command_exists tmux; then
        get_version tmux -V
    else
        echo ""
    fi
}

# ── git ─────────────────────────────────────────────────

sys_git_version() {
    if command_exists git; then
        get_version git --version
    else
        echo "未安装"
    fi
}

# ── Fonts ───────────────────────────────────────────────

sys_font_installed() {
    local font_name="$1"
    if command_exists fc-list; then
        fc-list 2>/dev/null | grep -qi "$font_name"
        return $?
    fi
    # Fallback for macOS without fontconfig
    ls ~/Library/Fonts/ 2>/dev/null | grep -qi "$font_name"
    if [[ $? -eq 0 ]]; then return 0; fi
    ls /Library/Fonts/ 2>/dev/null | grep -qi "$font_name"
    return $?
}

# ── oh-my-zsh ───────────────────────────────────────────

sys_omz_installed() {
    [[ -d "$HOME/.oh-my-zsh" ]]
}

sys_omz_theme() {
    if [[ -f "$HOME/.zshrc" ]]; then
        grep -E "^ZSH_THEME=" "$HOME/.zshrc" | head -1 | sed 's/ZSH_THEME=//' | tr -d '"'"'"
    else
        echo ""
    fi
}

sys_omz_plugins() {
    if [[ -f "$HOME/.zshrc" ]]; then
        grep -E "^plugins=" "$HOME/.zshrc" | head -1 | sed 's/plugins=(\(.*\))/\1/'
    else
        echo ""
    fi
}

sys_omz_custom_plugins() {
    local custom_dir="$HOME/.oh-my-zsh/custom/plugins"
    if [[ -d "$custom_dir" ]]; then
        ls -1 "$custom_dir" 2>/dev/null | grep -v "^example$"
    fi
}

# ── Full info snapshot ──────────────────────────────────

sys_print_info() {
    ui_subtitle "系统信息"
    ui_kv "操作系统"   "$(sys_os_display)"
    ui_kv "架构"       "$(sys_arch)"
    ui_kv "当前 Shell" "$(sys_shell)"
    ui_kv "终端"       "$(sys_terminal)"

    ui_subtitle "工具版本"
    ui_kv "zsh"        "$(sys_zsh_version)"
    ui_kv "bash"       "$(sys_bash_version)"
    ui_kv "git"        "$(sys_git_version)"
    ui_kv "tmux"       "$(sys_tmux_version || echo '未安装')"
    ui_kv "Homebrew"   "$(sys_brew_version)"

    if sys_omz_installed; then
        ui_subtitle "oh-my-zsh"
        ui_kv "安装路径"   "$HOME/.oh-my-zsh"
        ui_kv "主题"       "$(sys_omz_theme)"
        ui_kv "plugins"    "$(sys_omz_plugins)"
        local cp
        cp=$(sys_omz_custom_plugins)
        if [[ -n "$cp" ]]; then
            ui_kv "自定义插件" "$cp"
        fi
    fi
}
