# modules/awake.zsh — Keep the Mac awake (caffeinate), with a battery guard.
#
#   awake                     ARK_AWAKE_DEFAULT (2 h)
#   awake 45m | 1h30          for a duration
#   awake until 18:30         until a time
#   awake pid <pid>           while a process runs
#   awake forever             until `awake off`
#   awake -- <commande>       for the length of a command
#
# Runs in the background (see libexec/ark-awake) except the command mode.
# By default only the system stays awake; the screen may sleep (--screen).

zmodload zsh/datetime

ark_cfg ARK_AWAKE_DEFAULT     2h "Durée de awake sans argument (ex. 2h, 45m, 1h30)"
ark_cfg ARK_AWAKE_MIN_BATTERY 20 "awake s'arrête sous ce % sur batterie (0 = jamais)"
ark_cfg ARK_AWAKE_SCREEN      0  "1 = awake garde aussi l'écran allumé"

# ── Helpers ──────────────────────────────────────────────────────────────────

# Duration → seconds: 2h, 45m, 45min, 1h30, 1h30m, 90s, 20 (= minutes)
.ark.awake.duration() {
  local d=${1:l} s
  if   [[ $d =~ '^([0-9]+)h([0-9]{1,2})m?$' ]]; then (( match[2] < 60 )) || return 1; s=$(( match[1] * 3600 + match[2] * 60 ))
  elif [[ $d =~ '^([0-9]+)h$' ]];                then s=$(( match[1] * 3600 ))
  elif [[ $d =~ '^([0-9]+)(m|min)?$' ]];         then s=$(( match[1] * 60 ))
  elif [[ $d =~ '^([0-9]+)s$' ]];                then s=$(( match[1] ))
  else return 1; fi
  (( s > 0 )) || return 1
  print $s
}

# Seconds until HH:MM (or HHhMM), tomorrow if already past. $2 = now (tests)
.ark.awake.until() {
  local now=${2:-$EPOCHSECONDS} day target
  [[ $1 =~ '^([0-9]{1,2})[:hH]([0-9]{2})$' ]] || return 1
  (( match[1] < 24 && match[2] < 60 )) || return 1
  strftime -s day '%Y-%m-%d' $now
  strftime -r -s target '%Y-%m-%d %H:%M' "$day $match[1]:$match[2]" || return 1
  (( target <= now )) && (( target += 86400 ))
  print $(( target - now ))
}

# 4800 → « 1 h 20 », 720 → « 12 min », 40 → « 40 s »
.ark.awake.fmt() {
  local -i s=$1
  if   (( s >= 3600 )); then printf '%d h %02d\n' $(( s / 3600 )) $(( s % 3600 / 60 ))
  elif (( s >= 60 ));   then printf '%d min\n' $(( s / 60 ))
  else printf '%d s\n' $s; fi
}

# « <on_battery 0|1> <percent> » from pmset
.ark.awake.battery() {
  local out=$(pmset -g batt 2>/dev/null) on=0
  [[ $out == *"'Battery Power'"* ]] && on=1
  [[ $out =~ '([0-9]+)%' ]] || return 1
  print "$on $match[1]"
}

# ── Declarations ─────────────────────────────────────────────────────────────

ark_group   awake "Garder le Mac éveillé" "☕"
ark_command awake "awake"        "[durée] [--screen] [--no-battery-guard]" "Garde le Mac éveillé (défaut : $ARK_AWAKE_DEFAULT)"
ark_command awake "awake until"  "<HH:MM> [--screen]" "Jusqu'à une heure donnée"
ark_command awake "awake pid"    "<pid> [--screen]"   "Tant qu'un processus tourne"
ark_command awake "awake forever" "[--screen]"        "Sans limite, jusqu'à awake off"
ark_command awake "awake status" ""                   "Actif ou non, temps restant"
ark_command awake "awake off"    ""                   "Arrête"
ark_note    awake "awake -- <commande>" "Le temps d'une commande (ex. awake -- npm run build)"
ark_note    awake "awake …"             "Raccourci de ark awake"

awake() { ark awake "$@" }

# ── State: $ARK_STATE_DIR/awake ──────────────────────────────────────────────
# pid=<watcher> start=<epoch> end=<epoch|0> label=<text> screen=0|1 guard=<min %>

.ark.awake.read() {   # fills _ark_awake; cleans a state whose watcher is gone
  typeset -gA _ark_awake=()
  local f=$ARK_STATE_DIR/awake line
  [[ -r $f ]] || return 1
  while IFS= read -r line; do _ark_awake[${line%%=*}]=${line#*=}; done < "$f"
  # The pid must still be one of our watchers: after a reboot it may name
  # an unrelated process, which `awake off` must never kill.
  [[ $_ark_awake[pid] == <-> ]] && kill -0 $_ark_awake[pid] 2>/dev/null \
    && [[ $(ps -o command= -p $_ark_awake[pid] 2>/dev/null) == *libexec/ark-awake* ]] && return 0
  rm -f -- "$f"
  return 1
}

.ark.awake.stop() {   # stop the running watcher, wait up to 2 s
  .ark.awake.read || return 1
  local -i i pid=$_ark_awake[pid]
  kill $pid 2>/dev/null
  for (( i = 0; i < 20; i++ )); do kill -0 $pid 2>/dev/null || break; sleep 0.1; done
  rm -f -- "$ARK_STATE_DIR/awake"
  return 0
}

# ── Options ──────────────────────────────────────────────────────────────────

.ark.awake.opts() {   # sets reply (other args), _ark_awake_screen, _ark_awake_min
  typeset -g _ark_awake_screen=$ARK_AWAKE_SCREEN _ark_awake_min=$ARK_AWAKE_MIN_BATTERY
  [[ $_ark_awake_min == <-> ]] || _ark_awake_min=20
  reply=()
  local a
  for a in "$@"; do
    case $a in
      --screen)           _ark_awake_screen=1 ;;
      --no-battery-guard) _ark_awake_min=0 ;;
      *)                  reply+=("$a") ;;
    esac
  done
}

.ark.awake.extra() {   # <max positional args> — reject the rest (typos like --scren)
  (( ${#reply} > $1 )) || return 0
  ui_err "Argument inattendu : ${reply[$1+1]}"
  ui_hint "ark help awake"
  return 1
}

.ark.awake.left() { local -i l=$(( _ark_awake[end] - EPOCHSECONDS )); print $(( l > 0 ? l : 0 )) }

.ark.awake.flags() { (( _ark_awake_screen )) && print -- -dims || print -- -ims }

.ark.awake.require() {
  ark_has caffeinate && return 0
  ui_err "caffeinate introuvable : awake ne fonctionne que sur macOS"
  return 1
}

# ── Start ────────────────────────────────────────────────────────────────────

.ark.awake.start() {   # <secs> <label> [follow_pid]
  .ark.awake.require || return 1
  local state=$ARK_STATE_DIR/awake bat
  .ark.awake.stop
  mkdir -p "$ARK_STATE_DIR"
  nohup zsh -f "$ARK_HOME/libexec/ark-awake" "$state" "$1" "$_ark_awake_screen" "$_ark_awake_min" ${3:+"$3"} \
    >>"$ARK_STATE_DIR/awake.log" 2>&1 &!
  local -i pid=$! end=0
  (( $1 > 0 )) && end=$(( EPOCHSECONDS + $1 ))
  print -l "pid=$pid" "start=$EPOCHSECONDS" "end=$end" "label=$2" \
    "screen=$_ark_awake_screen" "guard=$_ark_awake_min" > "$state"

  if (( _ark_awake_screen )); then ui_ok "☕ Mac éveillé $2 · écran allumé"
  else ui_ok "☕ Mac éveillé $2 · l'écran peut s'éteindre"; fi
  if bat=$(.ark.awake.battery) && [[ ${bat% *} == 1 ]]; then
    if (( _ark_awake_min > 0 )); then ui_warn "Sur batterie (${bat#* } %) : arrêt automatique sous $_ark_awake_min %"
    else ui_warn "Sur batterie (${bat#* } %), sans garde-fou"; fi
  fi
  ui_hint "awake status · awake off"
}

# ── Commands ─────────────────────────────────────────────────────────────────

ark_awake() {
  local i=${@[(i)--]}
  if (( i <= $# )); then
    .ark.awake.opts "${@[1,i-1]}"
    .ark.awake.command "${@[i+1,-1]}"
    return
  fi
  .ark.awake.opts "$@"
  .ark.awake.extra 1 || return 1
  local d=${reply[1]:-$ARK_AWAKE_DEFAULT} secs
  if ! secs=$(.ark.awake.duration "$d"); then
    ui_err "Durée non comprise : $d (ex. 2h, 45m, 1h30)"
    return 1
  fi
  .ark.awake.start $secs "pendant $(.ark.awake.fmt $secs)"
}

# awake -- <commande>: caffeinate follows this shell, and is killed when the
# command ends, even on Ctrl-C (always block).
.ark.awake.command() {
  (( $# )) || { ui_err "Commande attendue après --"; ui_hint "awake -- npm run build"; return 1 }
  .ark.awake.require || return 1
  caffeinate $(.ark.awake.flags) -w $$ &!
  local -i caf=$! start=$EPOCHSECONDS rc=0
  ui_info "☕ Mac éveillé pendant : $*"
  {
    "$@"; rc=$?
  } always {
    kill $caf 2>/dev/null
  }
  local took=$(.ark.awake.fmt $(( EPOCHSECONDS - start )))
  if (( rc == 0 )); then
    ui_ok "Terminé en $took"
    ui_notify "ark · awake" "$1 terminé ($took)"
  else
    ui_err "Échec (code $rc) après $took"
    ui_notify "ark · awake" "$1 en échec (code $rc)"
  fi
  return $rc
}

ark_awake_until() {
  .ark.awake.opts "$@"
  .ark.awake.extra 1 || return 1
  local secs
  if ! secs=$(.ark.awake.until "${reply[1]:-}"); then
    ui_err "Heure attendue, ex. awake until 18:30"
    return 1
  fi
  .ark.awake.start $secs "jusqu'à ${reply[1]} ($(.ark.awake.fmt $secs))"
}

ark_awake_pid() {
  .ark.awake.opts "$@"
  .ark.awake.extra 1 || return 1
  local p=${reply[1]:-}
  if [[ $p != <-> ]] || ! kill -0 $p 2>/dev/null; then
    ui_err "Processus introuvable : ${p:-(aucun)}"
    ui_hint "awake pid <pid>  (pgrep -l <nom> pour le trouver)"
    return 1
  fi
  .ark.awake.start 0 "tant que le processus $p tourne" $p
}

ark_awake_forever() {
  .ark.awake.opts "$@"
  .ark.awake.extra 0 || return 1
  .ark.awake.start 0 "jusqu'à awake off"
}

ark_awake_status() {
  if ! .ark.awake.read; then
    ui_off "awake inactif"
    ui_hint "awake [durée]"
    return 0
  fi
  ui_title "☕ awake"
  ui_ok "Actif $_ark_awake[label]"
  ui_kv "Depuis" "$(.ark.awake.fmt $(( EPOCHSECONDS - _ark_awake[start] )))"
  (( _ark_awake[end] )) && ui_kv "Reste" "$(.ark.awake.fmt $(.ark.awake.left))"
  ui_kv "Écran" "$( (( _ark_awake[screen] )) && print 'reste allumé' || print "peut s'éteindre")"
  ui_kv "Batterie" "$( (( _ark_awake[guard] )) && print "arrêt sous $_ark_awake[guard] %" || print 'sans garde-fou')"
  ui_hint "awake off"
}

ark_awake_off() {
  if ! .ark.awake.stop; then
    ui_off "awake n'était pas actif"
    return 0
  fi
  ui_ok "awake arrêté : le Mac peut de nouveau se mettre en veille"
}

# ── Hooks ────────────────────────────────────────────────────────────────────

ark_hook_status_awake() {
  if ! .ark.awake.read; then ark_status_line off "inactif"
  elif (( _ark_awake[end] )); then ark_status_line ok "actif, encore $(.ark.awake.fmt $(.ark.awake.left))"
  else ark_status_line ok "actif $_ark_awake[label]"; fi
}

ark_hook_brief_awake() {   # no fork except ps (only when a session exists)
  REPLY=
  .ark.awake.read || return 0
  if (( _ark_awake[end] )); then
    local -i left=$(( _ark_awake[end] - EPOCHSECONDS ))
    (( left < 0 )) && left=0
    if (( left >= 3600 )); then printf -v REPLY '☕ %d h %02d' $(( left / 3600 )) $(( left % 3600 / 60 ))
    elif (( left >= 60 )); then REPLY="☕ $(( left / 60 )) min"
    else REPLY="☕ $left s"; fi
  else
    REPLY="☕ ∞"
  fi
}

ark_hook_doctor_awake() {
  if ark_has caffeinate && ark_has pmset; then ark_check ok "caffeinate et pmset disponibles"
  else ark_check err "caffeinate ou pmset introuvable" "awake ne fonctionne que sur macOS"; fi
  [[ -x $ARK_HOME/libexec/ark-awake ]] && ark_check ok "Veilleur prêt" \
    || ark_check err "libexec/ark-awake n'est pas exécutable" "chmod +x ${ARK_HOME/#$HOME/~}/libexec/ark-awake"
  .ark.awake.duration "$ARK_AWAKE_DEFAULT" >/dev/null && ark_check ok "Durée par défaut : $ARK_AWAKE_DEFAULT" \
    || ark_check err "Durée par défaut illisible : $ARK_AWAKE_DEFAULT" "ark config"
  if [[ $ARK_AWAKE_MIN_BATTERY == <-> ]] && (( ARK_AWAKE_MIN_BATTERY <= 100 )); then
    ark_check ok "Arrêt batterie : $( (( ARK_AWAKE_MIN_BATTERY )) && print "sous $ARK_AWAKE_MIN_BATTERY %" || print 'désactivé')"
  else
    ark_check err "Seuil de batterie invalide : $ARK_AWAKE_MIN_BATTERY" "ark config"
  fi
  if .ark.awake.read; then ark_check ok "Actif $_ark_awake[label]"
  else ark_check ok "Inactif, aucun reste d'une session précédente"; fi
}

ark_hook_config_awake() {
  ui_title "☕ awake"
  ark_ask_value ARK_AWAKE_DEFAULT "Durée sans argument (ex. 2h, 45m)"
  if ! .ark.awake.duration "$ARK_AWAKE_DEFAULT" >/dev/null; then
    ui_warn "Durée non comprise, je garde 2h"; ARK_AWAKE_DEFAULT=2h
  fi
  ark_ask_value ARK_AWAKE_MIN_BATTERY "Arrêt sous ce % sur batterie (0 = jamais)"
  if [[ $ARK_AWAKE_MIN_BATTERY != <-> ]] || (( ARK_AWAKE_MIN_BATTERY > 100 )); then
    ui_warn "Pourcentage invalide, je garde 20"; ARK_AWAKE_MIN_BATTERY=20
  fi
  ark_ask_yesno ARK_AWAKE_SCREEN "Garder aussi l'écran allumé par défaut ?"
}
