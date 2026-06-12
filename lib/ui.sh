#!/usr/bin/env bash
# lib/ui.sh - UI utilities: colors, prompts, multi-select

# ── Colors ──────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

# ── Icons ───────────────────────────────────────────────
ICON_OK="✅"
ICON_FAIL="❌"
ICON_SKIP="⏭️ "
ICON_INFO="ℹ️ "
ICON_WARN="⚠️ "
ICON_ARROW="→"

# ── Print helpers ───────────────────────────────────────

ui_print() {
    local color="$1"; shift
    echo -e "${color}$*${RESET}"
}

ui_title() {
    local title="$1"
    echo ""
    echo -e "${CYAN}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "${CYAN}${BOLD}  ${title}${RESET}"
    echo -e "${CYAN}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo ""
}

ui_subtitle() {
    local title="$1"
    echo ""
    echo -e "${BLUE}${BOLD}  ▸ ${title}${RESET}"
    echo -e "${DIM}  ──────────────────────────────────────────${RESET}"
}

ui_kv() {
    local key="$1"
    local value="$2"
    printf "    ${CYAN}%-22s${RESET} %s\n" "$key" "$value"
}

ui_blank() { echo ""; }

# ── Yes/No confirm ──────────────────────────────────────
# Returns 0 (true) for Yes, 1 (false) for No
ui_confirm() {
    local prompt="$1"
    local default="${2:-Y}"
    local hint
    if [[ "$default" == "Y" ]]; then
        hint="[Y/n]"
    else
        hint="[y/N]"
    fi
    while true; do
        echo -ne "  ${YELLOW}${ICON_ARROW} ${prompt} ${hint} ${RESET}"
        read -r answer
        answer="${answer:-$default}"
        case "$answer" in
            [Yy]|[Yy][Ee][Ss]) return 0 ;;
            [Nn]|[Nn][Oo])     return 1 ;;
            *) echo "  请输入 y 或 n" ;;
        esac
    done
}

# ── Multi-select ────────────────────────────────────────
# Usage: ui_multi_select "prompt" "item1|name|desc" "item2|name|desc" ...
# Result stored in global MULTI_SELECT_RESULT (array of selected ids)
MULTI_SELECT_RESULT=()

ui_multi_select() {
    local prompt="$1"
    shift
    local items=("$@")
    local count=${#items[@]}

    if [[ $count -eq 0 ]]; then
        MULTI_SELECT_RESULT=()
        return
    fi

    # selection state: 0=unselected, 1=selected
    local selected=()
    local i
    for ((i = 0; i < count; i++)); do
        selected[$i]=0
    done

    while true; do
        echo ""
        ui_print "$BLUE" "  $prompt"
        echo ""
        for ((i = 0; i < count; i++)); do
            local parts
            IFS='|' read -r _id _name _desc <<< "${items[$i]}"
            if [[ ${selected[$i]} -eq 1 ]]; then
                echo -e "    ${GREEN}[✓]${RESET} $((i + 1)). ${BOLD}${_name}${RESET} ${DIM}— ${_desc}${RESET}"
            else
                echo -e "    ${DIM}[ ]${RESET} $((i + 1)). ${_name} ${DIM}— ${_desc}${RESET}"
            fi
        done
        echo ""
        echo -ne "  ${YELLOW}输入数字切换选择 (回车确认, a 全选, n 全不选): ${RESET}"
        read -r input

        if [[ -z "$input" ]]; then
            break
        elif [[ "$input" == "a" || "$input" == "A" ]]; then
            for ((i = 0; i < count; i++)); do selected[$i]=1; done
        elif [[ "$input" == "n" || "$input" == "N" ]]; then
            for ((i = 0; i < count; i++)); do selected[$i]=0; done
        else
            for num in $input; do
                if [[ "$num" =~ ^[0-9]+$ ]] && [[ "$num" -ge 1 ]] && [[ "$num" -le "$count" ]]; then
                    local idx=$((num - 1))
                    selected[$idx]=$((1 - selected[$idx]))
                fi
            done
        fi
    done

    MULTI_SELECT_RESULT=()
    for ((i = 0; i < count; i++)); do
        if [[ ${selected[$i]} -eq 1 ]]; then
            local _id
            IFS='|' read -r _id _ _ <<< "${items[$i]}"
            MULTI_SELECT_RESULT+=("$_id")
        fi
    done
}
