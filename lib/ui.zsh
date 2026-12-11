# lib/ui.zsh — Everything ark prints or asks.
#
# Colors are recomputed on every call: none when the output is not a
# terminal or when NO_COLOR is set (https://no-color.org).
# ARK_COLOR=always|never|auto (default auto) overrides the terminal check.

typeset -g C_RESET= C_BOLD= C_DIM= C_RED= C_GREEN= C_YELLOW= C_BLUE= C_CYAN= C_MAGENTA=

# .ark.ui.colors [fd]  — enable colors if fd (default 1) is a terminal
.ark.ui.colors() {
  local mode=${ARK_COLOR:-auto}
  if [[ -z ${NO_COLOR:-} && ( $mode == always || ( $mode == auto && -t ${1:-1} ) ) ]]; then
    C_RESET=$'\e[0m' C_BOLD=$'\e[1m' C_DIM=$'\e[2m' C_RED=$'\e[31m' C_GREEN=$'\e[32m'
    C_YELLOW=$'\e[33m' C_BLUE=$'\e[34m' C_MAGENTA=$'\e[35m' C_CYAN=$'\e[36m'
  else
    C_RESET= C_BOLD= C_DIM= C_RED= C_GREEN= C_YELLOW= C_BLUE= C_CYAN= C_MAGENTA=
  fi
}

# .ark.ui.line <color> <symbol> <text…>
.ark.ui.line() { local c=$1 s=$2; shift 2; printf '  %s%s%s %s\n' "$c" "$s" "$C_RESET" "$*" }

ui_title() { .ark.ui.colors; printf '\n%s%s%s\n' "$C_BOLD" "$*" "$C_RESET" }
ui_ok()    { .ark.ui.colors;   .ark.ui.line "$C_GREEN"  ✔ "$@" }
ui_warn()  { .ark.ui.colors;   .ark.ui.line "$C_YELLOW" ⚠ "$@" }
ui_err()   { .ark.ui.colors 2; .ark.ui.line "$C_RED"    ✖ "$@" >&2 }
ui_info()  { .ark.ui.colors;   .ark.ui.line "$C_BLUE"   ℹ "$@" }
ui_off()   { .ark.ui.colors;   printf '  %s○ %s%s\n' "$C_DIM" "$*" "$C_RESET" }
ui_hint()  { .ark.ui.colors;   printf '    %s→ %s%s\n' "$C_DIM" "$*" "$C_RESET" }
ui_kv()    { .ark.ui.colors;   printf '  %s%s%s %s\n' "$C_DIM" "${(r:14:)1}" "$C_RESET" "$2" }

# ui_ask VAR "question"  — shows the current value; Enter keeps it
ui_ask() {
  local __var=$1 __q=$2 __answer
  .ark.ui.colors
  printf '  %s?%s %s %s[%s]%s : ' "$C_CYAN" "$C_RESET" "$__q" "$C_DIM" "${(P)__var}" "$C_RESET"
  read -r __answer || { print; return 0 }
  [[ -n $__answer ]] && typeset -g "$__var=$__answer"
  return 0
}

# ui_confirm "question"  — 0 on o/oui/y/yes, default no
ui_confirm() {
  local answer
  .ark.ui.colors
  printf '  %s?%s %s %s[o/N]%s ' "$C_CYAN" "$C_RESET" "$1" "$C_DIM" "$C_RESET"
  read -r answer || { print; return 1 }
  [[ ${answer:l} == (o|oui|y|yes) ]]
}

# ui_menu "title" "back label" item…  — sets REPLY to the index, 0 = back (also Enter, EOF)
ui_menu() {
  local title=$1 back=$2 answer
  local -i i
  shift 2
  .ark.ui.colors
  printf '\n%s%s%s\n' "$C_BOLD" "$title" "$C_RESET"
  for (( i = 1; i <= $#; i++ )); do printf '  %s%2d%s  %s\n' "$C_CYAN" $i "$C_RESET" "${@[i]}"; done
  printf '  %s%2d  %s%s\n' "$C_DIM" 0 "$back" "$C_RESET"
  while true; do
    printf '  %s›%s ' "$C_CYAN" "$C_RESET"
    read -r answer || { print; REPLY=0; return 0 }
    [[ -z $answer ]] && { REPLY=0; return 0 }
    if [[ $answer == <-> ]] && (( answer <= $# )); then REPLY=$answer; return 0; fi
  done
}

# ui_notify "title" "message"  — macOS notification, silent if unavailable
ui_notify() {
  (( $+commands[osascript] )) || return 0
  local t=${1//\\/\\\\} m=${2//\\/\\\\}
  t=${t//\"/\\\"} m=${m//\"/\\\"}
  osascript -e "display notification \"$m\" with title \"$t\"" >/dev/null 2>&1
  return 0
}
