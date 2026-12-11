# libexec/ark-awake: the background watcher

STATE=$ARK_STATE_DIR/awake

start_watcher() {   # secs screen min [pid]
  mkdir -p $ARK_STATE_DIR
  ARK_AWAKE_POLL=${ARK_AWAKE_POLL:-0.3} zsh -f $ARK_HOME/libexec/ark-awake $STATE "$@" >>$HOME/watcher.log 2>&1 &
  WPID=$!
  print "pid=$WPID" > $STATE
  sleep 0.2
}
mock_caffeinates() { pgrep -f "$ARK_HOME/tests/mocks/bin/caffeinate" | wc -l | tr -d ' ' }
teardown() { kill $WPID 2>/dev/null; pkill -f "$ARK_HOME/tests/mocks/bin/caffeinate" 2>/dev/null; true }

test_executable()          { assert_ok test -x $ARK_HOME/libexec/ark-awake }
test_ends_after_duration() { start_watcher 1 0 20; wait_pid_gone 5 $WPID
  assert_no_file $STATE; assert_logged 'caffeinate -ims -t 1'; assert_logged 'Terminé' }
test_screen_flag()         { start_watcher 1 1 20; wait_pid_gone 5 $WPID; assert_logged 'caffeinate -dims -t 1' }
test_follow_pid()          { sleep 1 & local p=$!; start_watcher 0 0 20 $p; wait_pid_gone 5 $WPID
  assert_logged 'processus suivi' }
test_battery_stop()        { MOCK_BATTERY='battery 15' start_watcher 0 0 20; wait_pid_gone 5 $WPID
  assert_no_file $STATE; assert_logged 'batterie sous 20 %'; assert_eq "$(mock_caffeinates)" 0 }
test_battery_on_ac_keeps() { start_watcher 0 0 20; sleep 1; assert_ok kill -0 $WPID; assert_file $STATE }
test_battery_guard_off()   { MOCK_BATTERY='battery 5' start_watcher 0 0 0; sleep 1; assert_ok kill -0 $WPID; assert_file $STATE }
test_term_is_silent()      { start_watcher 0 0 20; kill $WPID; wait_pid_gone 5 $WPID
  assert_no_file $STATE; assert_eq "$(grep -c osascript $MOCK_LOG)" 0; assert_eq "$(mock_caffeinates)" 0 }
test_keeps_foreign_state() { start_watcher 0 0 20; print 'pid=1' > $STATE; kill $WPID; wait_pid_gone 5 $WPID; assert_file $STATE }
test_caffeinate_dies_with_watcher() { start_watcher 0 0 20; kill -9 $WPID; sleep 1; assert_eq "$(mock_caffeinates)" 0 }
test_caffeinate_follows_watcher()   { start_watcher 0 0 20; assert_logged "caffeinate -ims -w $WPID" }
test_ends_promptly()                { ARK_AWAKE_POLL=30 start_watcher 1 0 20; wait_pid_gone 4 $WPID; assert_logged 'Terminé' }
test_term_before_first_poll()       { start_watcher 0 0 20; kill $WPID; wait_pid_gone 3 $WPID; assert_eq "$(mock_caffeinates)" 0 }
