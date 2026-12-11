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
