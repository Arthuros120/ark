# banner: full on the first terminal of the day, one-line summary after

export ARK_AWAKE_POLL=0.3
teardown() { awake off >/dev/null 2>&1; pkill -f "$ARK_HOME/tests/mocks/bin/caffeinate" 2>/dev/null; true }
in_shell() { zsh -f $1 -c "ARK_BANNER=${ARK_BANNER:-full}; source ./ark.plugin.zsh; print \${\${precmd_functions[(I).ark.banner.show]}:-0}" }

test_registered_when_interactive() { assert_eq "$(in_shell -i 2>/dev/null)" 1 }
test_not_registered_in_scripts()   { assert_eq "$(in_shell '' 2>/dev/null)" 0 }
test_not_registered_when_off()     { assert_eq "$(ARK_BANNER=off in_shell -i 2>/dev/null)" 0 }
test_removes_itself()              { precmd_functions=(.ark.banner.show); .ark.banner.show >/dev/null; assert_eq "${#precmd_functions}" 0 }
test_full_then_short()             { local first=$(.ark.banner.show) second=$(.ark.banner.show)
  assert_match "$first" 'ark help · ark doctor'; assert_match "$first" 'awake'
  assert_eq "$second" '  ▲ ark' }
test_full_again_next_day()         { .ark.banner.show >/dev/null; print 2001-01-01 > $ARK_STATE_DIR/banner-day
  assert_match "$(.ark.banner.show)" 'ark help · ark doctor' }
test_short_mode()                  { ARK_BANNER=short; assert_eq "$(.ark.banner.show)" '  ▲ ark' }
test_off_mode()                    { ARK_BANNER=off; assert_eq "$(.ark.banner.show)" '' }
test_brief_awake_duration()        { awake 1h >/dev/null; assert_match "$(ARK_BANNER=short .ark.banner.show)" '▲ ark · ☕ 1 h 00' }
test_brief_awake_forever()         { awake forever >/dev/null; assert_match "$(ARK_BANNER=short .ark.banner.show)" '▲ ark · ☕ ∞' }
test_brief_skips_disabled()        { awake 1h >/dev/null; mkdir -p $ARK_STATE_DIR; print awake > $ARK_STATE_DIR/modules-disabled
  assert_eq "$(ARK_BANNER=short .ark.banner.show)" '  ▲ ark' }
test_config_asks_banner()          { .ark.config.run <<< $'\n\n\n3\no' >/dev/null; assert_match "$(<$ARK_CONFIG_DIR/config.zsh)" 'ARK_BANNER=off' }
test_full_without_awake()          { mkdir -p $ARK_STATE_DIR; print awake > $ARK_STATE_DIR/modules-disabled
  assert_match "$(zsh -f -c 'source ./ark.plugin.zsh; .ark.banner.show' 2>&1)" 'ark help · ark doctor' }
