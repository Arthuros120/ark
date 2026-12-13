# lib/core.zsh — Command registry and the `ark` dispatcher.
#
# A module declares its commands; help, menu and completion are built from
# these declarations:
#
#   ark_group   awake "Garder le Mac éveillé" "☕"
#   ark_command awake "awake"       "[durée]"  "Garde le Mac éveillé"   → ark_awake
#   ark_command awake "awake until" "<HH:MM>"  "Jusqu'à une heure"      → ark_awake_until
#   ark_note    awake "awake -- <commande>"    "Le temps d'une commande"   (help only)
#
# Optional hooks, called when defined: ark_hook_status_<id>,
# ark_hook_doctor_<id>, ark_hook_config_<id>.

zmodload zsh/datetime   # EPOCHSECONDS, strftime (builtin, no fork)

typeset -ga ARK_ALL_MODULES=(awake term ark)
typeset -ga _ARK_GROUPS=() _ARK_PATHS=() _ARK_NOTES=()
typeset -gA _ARK_GROUP_TITLE=() _ARK_GROUP_ICON=() _ARK_PATH_GROUP=() _ARK_PATH_ARGS=() _ARK_PATH_DESC=()

# ── Declarations ─────────────────────────────────────────────────────────────

ark_group() {   # <id> "<title>" "<icon>"
  (( ${_ARK_GROUPS[(Ie)$1]} )) || _ARK_GROUPS+=("$1")
  _ARK_GROUP_TITLE[$1]=$2
  _ARK_GROUP_ICON[$1]=${3:-•}
}

ark_command() {   # <group> "<path>" "<args>" "<description>"
  (( ${_ARK_PATHS[(Ie)$2]} )) || _ARK_PATHS+=("$2")
  _ARK_PATH_GROUP[$2]=$1
  _ARK_PATH_ARGS[$2]=$3
  _ARK_PATH_DESC[$2]=$4
}

ark_note() { _ARK_NOTES+=("$1"$'\t'"$2"$'\t'"$3") }   # <group> "<usage>" "<description>"

# ── Helpers for modules ──────────────────────────────────────────────────────

ark_has() { (( $+commands[$1] )) }

ark_state_get() { [[ -r $ARK_STATE_DIR/$1 ]] && print -r -- "$(<$ARK_STATE_DIR/$1)" }
ark_state_set() { mkdir -p "$ARK_STATE_DIR" && print -r -- "$2" > "$ARK_STATE_DIR/$1" }
ark_state_rm()  { rm -f -- "$ARK_STATE_DIR/$1" }

# No subprocess: called for every module at shell start
ark_module_enabled() {
  [[ $1 == ark ]] && return 0
  local f=$ARK_STATE_DIR/modules-disabled line
  [[ -r $f ]] || return 0
  while IFS= read -r line; do [[ $line == $1 ]] && return 1; done < "$f"
  return 0
}

# ── Dispatcher ───────────────────────────────────────────────────────────────

ark() {
  emulate -L zsh
  if (( ! $# )); then
    if [[ -t 0 && -t 1 ]]; then .ark.menu; else .ark.help; fi
    return
  fi
  case $1 in
    help|-h|--help) shift; .ark.help "$@"; return ;;
    -v|--version)   print -r -- "ark $ARK_VERSION"; return ;;
  esac

  local p
  if (( $# >= 2 )) && (( ${+_ARK_PATH_GROUP[$1 $2]} )); then p="$1 $2"; shift 2
  elif (( ${+_ARK_PATH_GROUP[$1]} )); then p=$1; shift
  elif (( ${_ARK_GROUPS[(Ie)$1]} )); then .ark.help "$1"; return
  elif (( ${_ARK_PATHS[(I)$1 *]} )); then .ark.help "$1"; return   # « ark module »
  elif (( ${ARK_ALL_MODULES[(Ie)$1]} )) && ! ark_module_enabled "$1"; then
    ui_warn "Le module $1 est désactivé"
    ui_hint "ark module enable $1"
    return 1
  else
    ui_err "Commande inconnue : ark $*"
    ui_hint "ark help"
    return 1
  fi
  "ark_${p// /_}" "$@"
}

# ── Help ─────────────────────────────────────────────────────────────────────

.ark.header() {
  .ark.ui.colors
  printf '\n  %s%s▲ ark%s  %sv%s%s\n' "$C_BOLD" "$C_CYAN" "$C_RESET" "$C_DIM" "$ARK_VERSION" "$C_RESET"
}

.ark.help() {   # [group]
  local filter=${1:-} g p n line
  local -a parts
  local -i shown=0
  .ark.header
  [[ -z $filter ]] && printf '\n  %sUsage%s  ark <commande> [arguments]   %sark seul ouvre le menu%s\n' \
    "$C_BOLD" "$C_RESET" "$C_DIM" "$C_RESET"
  # filter = a group id, or the first word of some commands (« module »)
  local prefix= hit
  [[ -n $filter ]] && (( ! ${_ARK_GROUPS[(Ie)$filter]} )) && prefix=$filter
  for g in $_ARK_GROUPS; do
    if [[ -n $prefix ]]; then
      hit=0
      for p in $_ARK_PATHS; do [[ $p == "$prefix "* && $_ARK_PATH_GROUP[$p] == $g ]] && hit=1; done
      (( hit )) || continue
    elif [[ -n $filter && $filter != $g ]]; then
      continue
    fi
    (( shown++ ))
    printf '\n  %s%s  %s%s\n' "$C_BOLD" "$_ARK_GROUP_ICON[$g]" "$_ARK_GROUP_TITLE[$g]" "$C_RESET"
    for p in $_ARK_PATHS; do
      [[ $_ARK_PATH_GROUP[$p] == $g ]] || continue
      [[ -n $prefix && $p != "$prefix "* ]] && continue
      line="ark $p${_ARK_PATH_ARGS[$p]:+ $_ARK_PATH_ARGS[$p]}"
      printf '    %s%-36s%s %s\n' "$C_CYAN" "$line" "$C_RESET" "$_ARK_PATH_DESC[$p]"
    done
    for n in $_ARK_NOTES; do
      parts=("${(@ps:\t:)n}")
      [[ $parts[1] == $g && -z $prefix ]] || continue
      printf '    %s%-36s%s %s%s%s\n' "$C_MAGENTA" "$parts[2]" "$C_RESET" "$C_DIM" "$parts[3]" "$C_RESET"
    done
  done
  if (( ! shown )); then
    ui_err "Rien ne correspond à « $filter »"
    ui_hint "ark help"
    return 1
  fi
  print
}

# ── Menu ─────────────────────────────────────────────────────────────────────

.ark.menu() {
  local g p ARK_MENU_ARGS=
  local -a labels paths items
  for g in $_ARK_GROUPS; do labels+=("$_ARK_GROUP_ICON[$g]  $_ARK_GROUP_TITLE[$g]"); done
  .ark.header
  ui_menu "Que veux-tu faire ?" "Quitter" $labels
  (( REPLY )) || return 0
  g=$_ARK_GROUPS[REPLY]

  for p in $_ARK_PATHS; do
    [[ $_ARK_PATH_GROUP[$p] == $g ]] || continue
    paths+=("$p")
    items+=("$(printf '%-30s %s%s%s' "$p${_ARK_PATH_ARGS[$p]:+ $_ARK_PATH_ARGS[$p]}" "$C_DIM" "$_ARK_PATH_DESC[$p]" "$C_RESET")")
  done
  ui_menu "$_ARK_GROUP_ICON[$g]  $_ARK_GROUP_TITLE[$g]" "Retour" $items
  (( REPLY )) || { .ark.menu; return }
  p=$paths[REPLY]

  [[ -n $_ARK_PATH_ARGS[$p] ]] && ui_ask ARK_MENU_ARGS "Arguments $_ARK_PATH_ARGS[$p]"
  printf '  %s$ ark %s%s%s\n' "$C_DIM" "$p" "${ARK_MENU_ARGS:+ $ARK_MENU_ARGS}" "$C_RESET"
  ark ${=p} ${(z)ARK_MENU_ARGS}
}

# ── Completion (called by the autoloaded _ark file) ─────────────────────────

.ark.complete() {
  local p w
  local -a items
  local -A seen
  if (( CURRENT == 2 )); then
    items=('help:Aide')
    for p in $_ARK_PATHS; do
      w=${p%% *}
      (( ${+seen[$w]} )) && continue
      seen[$w]=1
      if (( ${+_ARK_PATH_DESC[$w]} )); then items+=("$w:$_ARK_PATH_DESC[$w]")
      else items+=("$w:$_ARK_GROUP_TITLE[$_ARK_PATH_GROUP[$p]]"); fi
    done
    _describe 'commande' items
  elif (( CURRENT == 3 )); then
    for p in ${(M)_ARK_PATHS:#$words[2] *}; do items+=("${p#* }:$_ARK_PATH_DESC[$p]"); done
    (( ${#items} )) && _describe 'sous-commande' items
  fi
}
