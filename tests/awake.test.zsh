# awake helpers: durations, times, formatting, battery

test_duration() {
  assert_eq "$(.ark.awake.duration 2h)" 7200;    assert_eq "$(.ark.awake.duration 45m)" 2700
  assert_eq "$(.ark.awake.duration 45min)" 2700; assert_eq "$(.ark.awake.duration 1h30)" 5400
  assert_eq "$(.ark.awake.duration 1H30M)" 5400; assert_eq "$(.ark.awake.duration 90s)" 90
  assert_eq "$(.ark.awake.duration 20)" 1200
}
test_duration_rejects() { local a; for a in 0 0m 0h00 -5m demain 2x '' 1h60; do assert_fail .ark.awake.duration "$a"; done }
test_until() {
  local now; zmodload zsh/datetime; strftime -r -s now '%Y-%m-%d %H:%M' '2026-12-08 10:00'
  assert_eq "$(.ark.awake.until 18:30 $now)" 30600
  assert_eq "$(.ark.awake.until 9h00 $now)" 82800
  assert_eq "$(.ark.awake.until 10:00 $now)" 86400
  assert_fail .ark.awake.until 24:00 $now; assert_fail .ark.awake.until 12:60 $now; assert_fail .ark.awake.until 7 $now
}
test_fmt() {
  assert_eq "$(.ark.awake.fmt 4800)" "1 h 20"; assert_eq "$(.ark.awake.fmt 3660)" "1 h 01"
  assert_eq "$(.ark.awake.fmt 720)" "12 min";  assert_eq "$(.ark.awake.fmt 40)" "40 s"
}
test_battery()         { assert_eq "$(.ark.awake.battery)" "0 100"; assert_eq "$(MOCK_BATTERY='battery 15' .ark.awake.battery)" "1 15" }
test_settings_defaults(){ assert_eq "$ARK_AWAKE_DEFAULT" 2h; assert_eq "$ARK_AWAKE_MIN_BATTERY" 20; assert_eq "$ARK_AWAKE_SCREEN" 0 }
