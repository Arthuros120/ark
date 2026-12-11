# lib/config.zsh — Declared settings and the `ark config` wizard.
#
# A module declares its settings at the top of its file:
#
#   ark_cfg ARK_AWAKE_DEFAULT 2h "Durée de awake sans argument"
#
# The config file ($ARK_CONFIG_DIR/config.zsh) is sourced before modules, so
# a saved value wins over the default. A module asks its questions in
# ark_hook_config_<id>; nothing is written before the recap is confirmed.

typeset -ga _ARK_CFG_KEYS=()
typeset -gA _ARK_CFG_COMMENT=()

ark_cfg() {   # VAR "default" "comment"
  (( ${_ARK_CFG_KEYS[(Ie)$1]} )) || _ARK_CFG_KEYS+=("$1")
  _ARK_CFG_COMMENT[$1]=$3
  (( ${+parameters[$1]} )) || typeset -g "$1=$2"
}

# ── Questions (Enter keeps the current value) ───────────────────────────────

ark_ask_value() { ui_ask "$1" "$2" }   # VAR "question"

ark_ask_choice() {   # VAR "question" option…
  local __var=$1 __q=$2 __o
  local -a __items
  shift 2
  for __o in "$@"; do
    if [[ $__o == ${(P)__var} ]]; then __items+=("$__o  (actuel)"); else __items+=("$__o"); fi
  done
  ui_menu "$__q" "Garder « ${(P)__var} »" $__items
  (( REPLY )) && typeset -g "$__var=${@[REPLY]}"
  return 0
}

ark_ask_yesno() {   # VAR "question"  → VAR = 1 or 0
  local __var=$1 __answer
  .ark.ui.colors
  printf '  %s?%s %s %s[%s]%s ' "$C_CYAN" "$C_RESET" "$2" "$C_DIM" "$( (( ${(P)__var} )) && print O/n || print o/N)" "$C_RESET"
  read -r __answer || { print; return 0 }
  case ${__answer:l} in
    o|oui|y|yes) typeset -g "$__var=1" ;;
    n|non|no)    typeset -g "$__var=0" ;;
  esac
  return 0
}

# ── Save ─────────────────────────────────────────────────────────────────────

.ark.config.save() {
  local k f=$ARK_CONFIG_DIR/config.zsh
  mkdir -p "$ARK_CONFIG_DIR" || return 1
  {
    print '# Réglages d'"'"'ark, écrits par « ark config ». Modifiables à la main.'
    for k in $_ARK_CFG_KEYS; do
      print
      [[ -n $_ARK_CFG_COMMENT[$k] ]] && print -r -- "# $_ARK_CFG_COMMENT[$k]"
      print -r -- "$k=${(q-)${(P)k}}"
    done
  } > "$f"
}

# ── Wizard ───────────────────────────────────────────────────────────────────

.ark.config.run() {
  local k m
  local -A before
  local -a changed
  for k in $_ARK_CFG_KEYS; do before[$k]=${(P)k}; done

  ui_title "Réglages d'ark"
  for m in $ARK_ALL_MODULES; do
    ark_module_enabled $m && (( $+functions[ark_hook_config_$m] )) && "ark_hook_config_$m"
  done

  for k in $_ARK_CFG_KEYS; do [[ ${(P)k} != $before[$k] ]] && changed+=("$k"); done
  if (( ! ${#changed} )); then
    ui_ok "Rien n'a changé"
    return 0
  fi

  ui_title "Récapitulatif"
  for k in $changed; do ui_kv "$k" "$before[$k] → ${(P)k}"; done
  if ui_confirm "Enregistrer ?"; then
    .ark.config.save && ui_ok "Enregistré dans ${ARK_CONFIG_DIR/#$HOME/~}/config.zsh"
  else
    for k in $changed; do typeset -g "$k=$before[$k]"; done
    ui_off "Annulé, rien n'a été enregistré"
  fi
}
