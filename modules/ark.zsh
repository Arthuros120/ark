# modules/ark.zsh — ark's own commands: status, doctor, config, modules, update,
# and the banner shown when a terminal opens.

ark_cfg ARK_BANNER full "Au lancement du terminal : full (complet le 1er du jour, synthèse ensuite), short (synthèse), off"

ark_group ark "ark" "▲"
ark_command ark "status"         ""      "État de chaque module"
ark_command ark "doctor"         ""      "Vérifie que tout fonctionne"
ark_command ark "config"         ""      "Change les réglages (questions, puis récapitulatif)"
ark_command ark "module list"    ""      "Modules actifs et désactivés"
ark_command ark "module enable"  "<id>"  "Active un module"
ark_command ark "module disable" "<id>"  "Désactive un module"
ark_command ark "update"         ""      "Met ark à jour (git pull)"

# ── status ───────────────────────────────────────────────────────────────────

ark_status_line() {   # ok|warn|err|off "text" [module]
  local m=${3:-${${funcstack[2]}#ark_hook_status_}} sym col
  .ark.ui.colors
  case $1 in
    ok)   sym=✔ col=$C_GREEN ;;
    warn) sym=⚠ col=$C_YELLOW ;;
    err)  sym=✖ col=$C_RED ;;
    *)    sym=○ col=$C_DIM ;;
  esac
  printf '  %s%s%s %-10s %s\n' "$col" "$sym" "$C_RESET" "$m" "$2"
}

ark_status() {
  local m
  ui_title "▲ ark v$ARK_VERSION"
  for m in $ARK_ALL_MODULES; do
    ark_module_enabled $m && (( $+functions[ark_hook_status_$m] )) && "ark_hook_status_$m"
  done
  return 0
}

# ── doctor ───────────────────────────────────────────────────────────────────

typeset -gi _ARK_DOC_OK=0 _ARK_DOC_WARN=0 _ARK_DOC_ERR=0

ark_check() {   # ok|warn|err "message" ["hint"]
  case $1 in
    ok)   ui_ok   "$2"; (( _ARK_DOC_OK++ )) ;;
    warn) ui_warn "$2"; (( _ARK_DOC_WARN++ )) ;;
    err)  ui_err  "$2" 2>&1; (( _ARK_DOC_ERR++ )) ;;
  esac
  [[ -n ${3:-} && $1 != ok ]] && ui_hint "$3"
  return 0
}

ark_doctor() {
  local m
  _ARK_DOC_OK=0 _ARK_DOC_WARN=0 _ARK_DOC_ERR=0
  ui_title "▲ ark"
  if is-at-least 5.8 $ZSH_VERSION; then ark_check ok "zsh $ZSH_VERSION"
  else ark_check err "zsh $ZSH_VERSION : il faut zsh 5.8 ou plus" "brew install zsh"; fi
  [[ -r $ARK_HOME/ark.plugin.zsh ]] && ark_check ok "Installé dans ${ARK_HOME/#$HOME/~}" \
    || ark_check err "Dossier d'ark introuvable : $ARK_HOME"
  if mkdir -p "$ARK_STATE_DIR" 2>/dev/null && [[ -w $ARK_STATE_DIR ]]; then ark_check ok "État : ${ARK_STATE_DIR/#$HOME/~}"
  else ark_check err "Impossible d'écrire dans $ARK_STATE_DIR"; fi
  if [[ -r $ARK_HOME/_ark ]] && (( ${fpath[(Ie)$ARK_HOME]} )); then ark_check ok "Complétion disponible"
  else ark_check warn "Complétion absente" "Recharge le shell : exec zsh"; fi

  for m in $ARK_ALL_MODULES; do
    ark_module_enabled $m && (( $+functions[ark_hook_doctor_$m] )) || continue
    ui_title "$_ARK_GROUP_ICON[$m] $m"
    "ark_hook_doctor_$m"
  done

  print
  local summary="$_ARK_DOC_OK ok · $_ARK_DOC_WARN avertissement(s) · $_ARK_DOC_ERR erreur(s)"
  if (( _ARK_DOC_ERR )); then ui_err "$summary" 2>&1; return 1
  elif (( _ARK_DOC_WARN )); then ui_warn "$summary"
  else ui_ok "$summary"; fi
}
autoload -Uz is-at-least

ark_config() { .ark.config.run }

# ── modules ──────────────────────────────────────────────────────────────────

.ark.module.check() {   # <id> — a module that can be switched
  if [[ -z ${1:-} ]]; then ui_err "Module attendu"; ui_hint "ark module list"; return 1; fi
  if [[ $1 == ark ]]; then ui_err "Le module ark ne se désactive pas"; return 1; fi
  if (( ! ${ARK_ALL_MODULES[(Ie)$1]} )); then ui_err "Module inconnu : $1"; ui_hint "ark module list"; return 1; fi
}

ark_module_list() {
  local m
  ui_title "Modules"
  for m in $ARK_ALL_MODULES; do
    if ark_module_enabled $m; then ui_ok "$m"; else ui_off "$m (désactivé)"; fi
  done
}

ark_module_disable() {
  .ark.module.check "${1:-}" || return 1
  ark_module_enabled $1 || { ui_ok "$1 est déjà désactivé"; return 0 }
  mkdir -p "$ARK_STATE_DIR" && print -r -- "$1" >> "$ARK_STATE_DIR/modules-disabled"
  ui_ok "$1 désactivé"
  ui_hint "exec zsh pour recharger"
}

ark_module_enable() {
  .ark.module.check "${1:-}" || return 1
  local f=$ARK_STATE_DIR/modules-disabled
  ark_module_enabled $1 && { ui_ok "$1 est déjà actif"; return 0 }
  local -a keep=(${(f)"$(<$f)"})
  print -rl -- ${keep:#$1} > "$f"
  ui_ok "$1 activé"
  ui_hint "exec zsh pour recharger"
}

# ── update ───────────────────────────────────────────────────────────────────

ark_update() {
  local g=(git -C "$ARK_HOME")
  if ! $g rev-parse --git-dir >/dev/null 2>&1; then
    ui_err "${ARK_HOME/#$HOME/~} n'est pas un dépôt git : mets ark à jour à la main"; return 1
  fi
  if ! $g rev-parse --abbrev-ref '@{u}' >/dev/null 2>&1; then
    ui_err "Aucun dépôt distant suivi : impossible de mettre à jour"
    ui_hint "git -C ${ARK_HOME/#$HOME/~} branch -u origin/main"; return 1
  fi
  if [[ -n $($g status --porcelain 2>/dev/null) ]]; then
    ui_err "Il reste des modifications non commitées dans ${ARK_HOME/#$HOME/~}"
    ui_hint "Commite-les ou mets-les de côté (git stash), puis relance"; return 1
  fi
  local before=$($g rev-parse --short HEAD)
  if ! $g pull -q --ff-only 2>&1; then
    ui_err "La mise à jour a échoué (historique divergent ?)"; return 1
  fi
  local after=$($g rev-parse --short HEAD)
  if [[ $before == $after ]]; then ui_ok "ark est déjà à jour ($after)"
  else ui_ok "ark mis à jour : $before → $after"; fi
  ui_hint "exec zsh pour recharger"
}

# ── config ───────────────────────────────────────────────────────────────────

ark_hook_config_ark() {
  ui_title "▲ ark"
  ark_ask_choice ARK_BANNER "Affichage au lancement du terminal" full short off
}

# ── Banner ───────────────────────────────────────────────────────────────────
# Shown at the first prompt (never while loading). Full status on the first
# terminal of the day, then one line built from ark_hook_brief_<id>: each hook
# sets REPLY to a short fragment, or leaves it empty when there is nothing to
# say. Hooks must not fork: this runs in every new terminal.

.ark.banner.first_today() {   # 0 the first time it is called on a given day
  local today seen= f=$ARK_STATE_DIR/banner-day
  strftime -s today '%Y-%m-%d' $EPOCHSECONDS
  [[ -r $f ]] && IFS= read -r seen < "$f"
  [[ $seen == $today ]] && return 1
  mkdir -p "$ARK_STATE_DIR" && print -r -- "$today" > "$f"
  return 0
}

.ark.banner.full() {
  ark_status
  .ark.ui.colors
  printf '  %sark help · ark doctor%s\n\n' "$C_DIM" "$C_RESET"
}

.ark.banner.short() {
  local m
  local -a items
  .ark.ui.colors
  items=("${C_BOLD}${C_CYAN}▲ ark${C_RESET}")
  for m in $ARK_ALL_MODULES; do
    ark_module_enabled $m && (( $+functions[ark_hook_brief_$m] )) || continue
    REPLY=
    "ark_hook_brief_$m"
    [[ -n $REPLY ]] && items+=("$REPLY")
  done
  print -r -- "  ${(j: · :)items}"
}

.ark.banner.show() {
  precmd_functions=(${precmd_functions:#.ark.banner.show})
  case $ARK_BANNER in
    off)  return 0 ;;
    full) if .ark.banner.first_today; then .ark.banner.full; return; fi ;;
  esac
  .ark.banner.short
}

[[ -o interactive && $ARK_BANNER != off ]] && precmd_functions+=(.ark.banner.show)
