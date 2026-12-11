# Assertions for ark tests. Each failing assertion prints a message and
# increments ASSERT_FAILS; the runner fails the test if it is non-zero.

typeset -gi ASSERT_FAILS=0

.assert.fail() {
  (( ASSERT_FAILS++ ))
  print -u2 -r -- "FAIL ${funcfiletrace[2]:t}: $*"
  return 1
}

assert_eq()     { [[ $1 == "$2" ]] || .assert.fail "expected «$2», got «$1»" }
assert_match()  { [[ $1 == *"$2"* ]] || .assert.fail "«$1» does not contain «$2»" }
assert_ok()     { "$@" >/dev/null 2>&1 || .assert.fail "expected success: $*" }
assert_fail()   { ! "$@" >/dev/null 2>&1 || .assert.fail "expected failure: $*" }
assert_file()   { [[ -e $1 ]] || .assert.fail "missing file $1" }
assert_no_file(){ [[ ! -e $1 ]] || .assert.fail "unexpected file $1" }
assert_logged() { grep -qF -- "$1" "$MOCK_LOG" 2>/dev/null || .assert.fail "not in mock log: $1" }

# Wait up to $1 seconds for process $2 to exit
wait_pid_gone() {
  local -i i
  for (( i = 0; i < $1 * 10; i++ )); do kill -0 $2 2>/dev/null || return 0; sleep 0.1; done
  .assert.fail "process $2 still running after $1 s"
}
