#!/usr/bin/env bash
# lib/utils.sh - Common utilities

# ── Command detection ───────────────────────────────────
command_exists() {
    command -v "$1" &>/dev/null
}

get_version() {
    local cmd="$1"
    local flag="${2:---version}"
    local raw
    raw=$("$cmd" $flag 2>/dev/null | head -1) || return 1
    # Try to extract a semver-like pattern
    local ver
    ver=$(echo "$raw" | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1)
    if [[ -n "$ver" ]]; then
        echo "$ver"
    else
        echo "$raw"
    fi
}

# ── Backup ──────────────────────────────────────────────
backup_file() {
    local src="$1"
    if [[ ! -e "$src" ]]; then
        return 0
    fi
    local backup_dir="$PROJECT_DIR/results/backup_$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$backup_dir"
    cp -a "$src" "$backup_dir/"
    echo "$backup_dir/$(basename "$src")"
}

# ── JSON helpers (python3 based) ────────────────────────
# macOS ships python3, guaranteed available

json_len() {
    python3 -c "
import json, sys
with open(sys.argv[1]) as f:
    data = json.load(f)
print(len(data))
" "$1" 2>/dev/null
}

json_field() {
    python3 -c "
import json, sys
with open(sys.argv[1]) as f:
    data = json.load(f)
idx = int(sys.argv[2])
key = sys.argv[3]
val = data[idx].get(key, '')
if isinstance(val, dict):
    import platform
    os_name = 'darwin' if platform.system() == 'Darwin' else 'linux'
    print(val.get(os_name, ''))
elif isinstance(val, list):
    print(' '.join(str(v) for v in val))
else:
    print(val)
" "$1" "$2" "$3" 2>/dev/null
}

json_field_raw() {
    python3 -c "
import json, sys
with open(sys.argv[1]) as f:
    data = json.load(f)
idx = int(sys.argv[2])
key = sys.argv[3]
val = data[idx].get(key, '')
if isinstance(val, bool):
    print('true' if val else 'false')
elif isinstance(val, dict):
    import json as j
    print(j.dumps(val, ensure_ascii=False))
elif isinstance(val, list):
    print(' '.join(str(v) for v in val))
else:
    print(val)
" "$1" "$2" "$3" 2>/dev/null
}

# Get install command for current OS
json_install_cmd() {
    python3 -c "
import json, sys, platform
with open(sys.argv[1]) as f:
    data = json.load(f)
idx = int(sys.argv[2])
install_map = data[idx].get('install', {})
os_name = 'darwin' if platform.system() == 'Darwin' else 'linux'
cmd = install_map.get(os_name, '')
print(cmd)
" "$1" "$2" 2>/dev/null
}

# ── Result tracking ─────────────────────────────────────
RESULT_ITEMS=()

result_add() {
    local status="$1"   # success | fail | skip
    local name="$2"
    local detail="${3:-}"
    RESULT_ITEMS+=("${status}|${name}|${detail}")
}

result_print_summary() {
    ui_title "安装结果汇总"

    local s_ok=0 s_fail=0 s_skip=0

    for entry in "${RESULT_ITEMS[@]}"; do
        IFS='|' read -r status name detail <<< "$entry"
        case "$status" in
            success)
                echo -e "    ${GREEN}${ICON_OK} ${name}${RESET} ${DIM}${detail}${RESET}"
                ((s_ok++)) || true
                ;;
            fail)
                echo -e "    ${RED}${ICON_FAIL} ${name}${RESET}"
                if [[ -n "$detail" ]]; then
                    echo -e "         ${DIM}${detail}${RESET}"
                fi
                ((s_fail++)) || true
                ;;
            skip)
                echo -e "    ${DIM}${ICON_SKIP} ${name} — 已跳过${RESET}"
                ((s_skip++)) || true
                ;;
        esac
    done

    echo ""
    echo -e "    合计: ${GREEN}${s_ok} 成功${RESET} | ${RED}${s_fail} 失败${RESET} | ${DIM}${s_skip} 跳过${RESET}"

    if [[ $s_fail -gt 0 ]]; then
        echo ""
        echo -e "    ${YELLOW}${ICON_WARN} 失败项详情:${RESET}"
        for entry in "${RESULT_ITEMS[@]}"; do
            IFS='|' read -r status name detail <<< "$entry"
            if [[ "$status" == "fail" ]]; then
                echo -e "      ${RED}• ${name}${RESET}"
                if [[ -n "$detail" ]]; then
                    # indent multiline detail
                    echo "$detail" | while IFS= read -r line; do
                        echo -e "        ${DIM}${line}${RESET}"
                    done
                fi
            fi
        done
    fi
}

# ── Safe execution wrapper ──────────────────────────────
# Usage: safe_exec "description" command arg1 arg2 ...
# Returns command's exit code
safe_exec() {
    local desc="$1"
    shift
    local output ret
    output=$("$@" 2>&1)
    ret=$?
    if [[ $ret -ne 0 ]]; then
        _log_write "ERROR" "$desc — exit $ret: $output"
        return $ret
    fi
    _log_write "INFO" "$desc — ok"
    return 0
}
