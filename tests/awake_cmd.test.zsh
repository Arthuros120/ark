# awake commands: start, replace, forever, until, pid, command mode, status, off

export ARK_AWAKE_POLL=0.3
STATE=$ARK_STATE_DIR/awake
caf_count() { pgrep -f "mocks/bin/caffeinate $1" | wc -l | tr -d ' ' }
teardown()  { awake off >/dev/null 2>&1; pkill -f "$ARK_HOME/tests/mocks/bin/caffeinate" 2>/dev/null; true }

test_default_two_hours()  { awake >/dev/null; .ark.awake.read; assert_eq $(( _ark_awake[end] - _ark_awake[start] )) 7200
  assert_eq "$_ark_awake[screen]" 0; assert_eq "$_ark_awake[guard]" 20; sleep 0.5; assert_logged 'caffeinate -ims -t 7200' }
test_default_from_config(){ ARK_AWAKE_DEFAULT=45m; awake >/dev/null; sleep 0.5; assert_logged 'caffeinate -ims -t 2700' }
test_screen_option()      { awake 45m --screen >/dev/null; sleep 0.5; assert_logged 'caffeinate -dims -t 2700' }
test_screen_from_config() { ARK_AWAKE_SCREEN=1; awake 1h >/dev/null; sleep 0.5; assert_logged 'caffeinate -dims -t 3600' }
test_no_guard_option()    { awake --no-battery-guard >/dev/null; .ark.awake.read; assert_eq "$_ark_awake[guard]" 0 }
test_forever()            { awake forever >/dev/null; .ark.awake.read; assert_eq "$_ark_awake[end]" 0; sleep 0.5; assert_logged 'caffeinate -ims' }
test_until()              { assert_match "$(awake until 23:59)" "jusqu'à 23:59"; .ark.awake.read; assert_ok test $_ark_awake[end] -gt 0 }
test_pid()                { sleep 30 & local p=$!; assert_match "$(awake pid $p)" "tant que le processus $p tourne"; sleep 0.5
  assert_file $STATE; kill $p; .ark.awake.read; wait_pid_gone 5 $_ark_awake[pid]; assert_no_file $STATE; assert_logged 'processus suivi' }
test_restart_replaces()   { awake 1h >/dev/null; sleep 0.5; .ark.awake.read; local old=$_ark_awake[pid]; awake 2h >/dev/null; sleep 0.5
  assert_fail kill -0 $old; assert_eq "$(caf_count '-ims -t 3600')" 0; assert_eq "$(caf_count '-ims -t 7200')" 1; assert_file $STATE }
test_off()                { awake >/dev/null; sleep 0.3; assert_match "$(awake off)" 'arrêté'; assert_no_file $STATE; sleep 0.5; assert_eq "$(caf_count)" 0 }
test_off_when_inactive()  { assert_match "$(awake off)" "n'était pas actif" }
test_status_inactive()    { assert_match "$(awake status)" 'awake inactif' }
test_status_active()      { awake 1h >/dev/null; local s=$(awake status); assert_match "$s" 'pendant 1 h 00'; assert_match "$s" 'Reste'
  assert_match "$s" "peut s'éteindre"; assert_match "$s" 'arrêt sous 20 %' }
test_stale_state_cleaned(){ awake >/dev/null; .ark.awake.read; kill -9 $_ark_awake[pid]; sleep 0.2
  assert_match "$(awake status)" 'inactif'; assert_no_file $STATE; assert_ok ark doctor }
test_bad_inputs()         { local a; for a in 0 -5m demain; do assert_fail awake $a; done
  assert_match "$(awake demain 2>&1)" 'Durée non comprise : demain'
  assert_fail awake until 24:00; assert_fail awake until; assert_fail awake pid abc; assert_fail awake pid 999999; assert_fail awake pid
  assert_no_file $STATE }
test_command_mode_ok()    { awake -- sleep 0.3 >/dev/null; assert_eq $? 0; assert_logged "caffeinate -ims -w $$"; assert_logged "sleep terminé" }
test_command_mode_rc()    { awake -- false >/dev/null 2>&1; assert_eq $? 1; assert_logged 'false en échec (code 1)'
  sleep 0.3; assert_eq "$(caf_count "-ims -w $$")" 0 }
test_command_mode_screen(){ awake --screen -- sleep 0.3 >/dev/null; assert_logged "caffeinate -dims -w $$" }
test_command_mode_empty() { assert_fail awake -- }
test_battery_warning()    { assert_match "$(MOCK_BATTERY='battery 50' awake 2>&1)" 'Sur batterie (50 %) : arrêt automatique sous 20 %' }
test_battery_no_guard_warning(){ assert_match "$(MOCK_BATTERY='battery 50' awake --no-battery-guard 2>&1)" 'sans garde-fou' }
test_status_line()        { awake 1h >/dev/null; assert_match "$(ark status)" 'actif, encore' }
test_status_line_off()    { assert_match "$(ark status)" 'inactif' }
test_doctor_ok()          { assert_ok ark doctor }
test_doctor_bad_setting() { ARK_AWAKE_MIN_BATTERY=abc; assert_fail ark doctor }
test_help()               { local h=$(ark help awake); assert_match "$h" 'ark awake until <HH:MM>'; assert_match "$h" 'awake -- <commande>' }
test_config_hook()        { .ark.config.run <<< $'45m\n15\no\n\no' >/dev/null; assert_match "$(<$ARK_CONFIG_DIR/config.zsh)" 'ARK_AWAKE_DEFAULT=45m'
  assert_match "$(<$ARK_CONFIG_DIR/config.zsh)" 'ARK_AWAKE_MIN_BATTERY=15'; assert_match "$(<$ARK_CONFIG_DIR/config.zsh)" 'ARK_AWAKE_SCREEN=1' }
test_config_rejects_bad() { .ark.config.run <<< $'demain\n150\n\nn' >/dev/null 2>&1; assert_eq "$ARK_AWAKE_DEFAULT" 2h; assert_eq "$ARK_AWAKE_MIN_BATTERY" 20 }
test_reused_pid_not_killed() { sleep 30 & local p=$!; mkdir -p $ARK_STATE_DIR; print -l "pid=$p" start=1 end=0 label=x screen=0 guard=20 > $STATE
  assert_match "$(awake status)" 'inactif'; print -l "pid=$p" start=1 end=0 label=x screen=0 guard=20 > $STATE
  awake off >/dev/null; assert_ok kill -0 $p; kill $p }
test_extra_args_rejected()   { assert_fail awake 2h junk; assert_match "$(awake 2h --scren 2>&1)" 'Argument inattendu : --scren'
  assert_fail awake until 18:30 x; assert_fail awake forever x; assert_no_file $STATE }
test_remaining_never_negative() { awake 1h >/dev/null; sed -i.bak 's/^end=.*/end=1/' $STATE; local s=$(awake status); [[ $s != *'Reste'*'-'* ]] || .assert.fail "negative: $s" }
