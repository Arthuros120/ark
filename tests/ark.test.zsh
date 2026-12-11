# module ark: status, doctor, config, module, update; completion file

export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

clean_clone() {   # $HOME/r: clone of a bare repo, with upstream
  git init -q --bare $HOME/b.git
  git clone -q $HOME/b.git $HOME/r 2>/dev/null
  print x > $HOME/r/f && git -C $HOME/r add f && git -C $HOME/r commit -qm init && git -C $HOME/r push -qu origin HEAD 2>/dev/null
}

test_help_shows_core_cmds()  { local h=$(ark help); assert_match "$h" 'ark doctor'; assert_match "$h" 'ark module enable <id>'; assert_match "$h" 'ark update' }
test_status_calls_hooks()    { ark_hook_status_ark() { ark_status_line ok "tout va bien" }; assert_match "$(ark status)" 'tout va bien' }
test_status_line_format()    { assert_match "$(ark_status_line warn 'arrêté' awake)" '⚠ awake' }
test_module_disable_enable() { ark module disable awake >/dev/null; assert_match "$(<$ARK_STATE_DIR/modules-disabled)" awake
  ark module enable awake >/dev/null; assert_eq "$(grep -c awake $ARK_STATE_DIR/modules-disabled)" 0 }
test_module_refuses_core()   { assert_fail ark module disable ark; assert_fail ark module disable nope; assert_fail ark module enable }
test_module_list()           { ark module disable awake >/dev/null; local l=$(ark module list); assert_match "$l" 'awake'; assert_match "$l" 'désactivé' }
test_doctor_summary()        { assert_match "$(ark doctor 2>&1)" ' ok · ' }
test_doctor_counts_errors()  { ark_hook_doctor_ark() { ark_check err "cassé" "répare" }; assert_fail ark doctor; assert_match "$(ark doctor 2>&1)" '1 erreur' }
test_config_cmd()            { assert_match "$(ark config < /dev/null)" "Rien n'a changé" }
test_update_refuses_no_git() { ARK_HOME=$HOME/notgit; mkdir -p $ARK_HOME; assert_fail ark update; assert_match "$(ark update 2>&1)" 'pas un dépôt git' }
test_update_refuses_no_upstream() { ARK_HOME=$HOME/r; git init -q $ARK_HOME; assert_fail ark update; assert_match "$(ark update 2>&1)" 'distant' }
test_update_refuses_dirty()  { clean_clone; ARK_HOME=$HOME/r; touch $HOME/r/x; assert_fail ark update; assert_match "$(ark update 2>&1)" 'modifications' }
test_update_ok()             { clean_clone; ARK_HOME=$HOME/r; assert_ok ark update; assert_match "$(ark update 2>&1)" 'exec zsh' }
test_completion_file()       { assert_eq "$(head -1 _ark)" '#compdef ark awake' }
test_completion_words()      { local -a got; _describe() { got+=(${(P)2}) }; CURRENT=2; words=(ark ''); .ark.complete
  assert_match "${(j:,:)got}" 'doctor:'; assert_match "${(j:,:)got}" 'module:' }
