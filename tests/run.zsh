#!/usr/bin/env zsh
# Test runner for ark.
#
#   zsh tests/run.zsh            every tests/*.test.zsh
#   zsh tests/run.zsh awake      only tests/awake.test.zsh
#
# Each test_* function runs in its own `zsh -f` process with a throwaway
# HOME, ark's config/state dirs inside it, and tests/mocks/bin first in PATH,
# so nothing touches the real system. Optional setup/teardown functions in a
# test file run around every test.

emulate -L zsh
setopt null_glob

ROOT=${0:A:h:h}
if [[ -t 1 ]]; then G=$'\e[32m' R=$'\e[31m' D=$'\e[2m' B=$'\e[1m' N=$'\e[0m'; else G= R= D= B= N=; fi

# Tests run in a UTF-8 locale, like a real terminal
UTF8=C.UTF-8
locale -a 2>/dev/null | grep -qix "c.utf-\{0,1\}8" || UTF8=en_US.UTF-8

files=($ROOT/tests/*.test.zsh)
[[ -n ${1:-} ]] && files=(${(M)files:#*/$1.test.zsh})
(( ${#files} )) || { print -u2 "No test file for '${1:-}'"; exit 1 }

integer passed=0 failed=0
for file in $files; do
  printf '\n%s%s%s\n' "$B" "${file:t:r:r}" "$N"
  for t in ${(f)"$(grep -oE '^test_[A-Za-z0-9_]+' $file)"}; do
    tmp=$(mktemp -d)
    out=$(cd $ROOT && HOME=$tmp ARK_CONFIG_DIR=$tmp/.config/ark ARK_STATE_DIR=$tmp/.local/state/ark \
      MOCK_LOG=$tmp/mock.log LC_ALL=$UTF8 PATH=$ROOT/tests/mocks/bin:$PATH NO_COLOR= \
      zsh -f -c '
        source tests/lib/assert.zsh
        if [[ -r ark.plugin.zsh ]]; then source ./ark.plugin.zsh; else source lib/ui.zsh; fi
        source "$1"
        (( $+functions[setup] )) && setup
        "$2"
        (( $+functions[teardown] )) && teardown
        exit $(( ASSERT_FAILS > 0 ))' _ $file $t 2>&1)
    rc=$?
    rm -rf $tmp
    if (( rc == 0 )); then
      (( passed++ )); printf '  %s✔%s %s\n' "$G" "$N" "$t"
    else
      (( failed++ )); printf '  %s✖ %s%s\n' "$R" "$t" "$N"
      [[ -n $out ]] && print -r -- "$out" | sed 's/^/      /'
    fi
  done
done

printf '\n%s%d passed%s' "$G" $passed "$N"
(( failed )) && printf ', %s%d failed%s' "$R" $failed "$N"
print
(( failed == 0 ))
