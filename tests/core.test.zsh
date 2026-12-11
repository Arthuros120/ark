# core: registry, dispatcher, help, menu, state

setup_fake() {
  _ARK_GROUPS=() _ARK_PATHS=()   # only the fake module
  ark_group demo "Démo" "★"
  ark_command demo "demo" "[x]" "Racine"
  ark_command demo "demo hello" "<nom>" "Salue"
  ark_demo()       { print "root:$*" }
  ark_demo_hello() { print "hello:$1" }
}

test_dispatch_sub()      { setup_fake; assert_eq "$(ark demo hello Bob)" "hello:Bob" }
test_dispatch_root()     { setup_fake; assert_eq "$(ark demo 2h)" "root:2h" }
test_dispatch_root_noarg(){ setup_fake; assert_eq "$(ark demo)" "root:" }
test_group_without_root(){ ark_group solo "Solo" "◆"; ark_command solo "solo go" "" "Part"; assert_match "$(ark solo)" 'ark solo go' }
test_unknown()           { assert_fail ark nope; assert_match "$(ark nope 2>&1)" 'Commande inconnue : ark nope' }
test_version()           { assert_eq "$(ark -v)" "ark $(<VERSION)"; assert_eq "$(ark --version)" "ark $(<VERSION)" }
test_note_in_help()      { setup_fake; ark_note demo "demo -- <cmd>" "Le temps d'une commande"; assert_match "$(ark help demo)" "Le temps d'une commande" }
test_help_lists()        { setup_fake; local h=$(ark help); assert_match "$h" 'ark demo hello <nom>'; assert_match "$h" 'Salue'; assert_match "$h" '★  Démo' }
test_help_group_filter() { setup_fake; ark_group other "Autre" "•"; ark_command other "other" "" "Ailleurs"
  local h=$(ark help demo); assert_match "$h" 'Salue'; [[ $h != *Ailleurs* ]] || .assert.fail "filter leaked" }
test_help_unknown_group(){ assert_fail ark help zzz }
test_no_tty_help()       { setup_fake; local out=$(ark | cat); assert_match "$out" 'ark demo'; assert_eq "$(print -r -- $out | grep -c $'\e')" 0 }
test_menu_runs_command() { setup_fake; local out=$(.ark.menu <<< $'1\n2\nBob'); assert_match "$out" 'hello:Bob' }
test_state_roundtrip()   { ark_state_set foo bar; assert_eq "$(ark_state_get foo)" bar; ark_state_rm foo; assert_no_file $ARK_STATE_DIR/foo }
test_has()               { assert_ok ark_has zsh; assert_fail ark_has definitely-not-a-cmd }
test_disable_env()       { assert_eq "$(ARK_DISABLE=1 zsh -fc 'source ./ark.plugin.zsh; whence ark')" "" }
test_home_from_location(){ assert_eq "$ARK_HOME" "$PWD" }
test_fpath_has_home()    { assert_ok eval '(( ${fpath[(Ie)$ARK_HOME]} ))' }
test_disabled_module()   { mkdir -p $ARK_STATE_DIR; print awake > $ARK_STATE_DIR/modules-disabled
  assert_fail ark_module_enabled awake; assert_ok ark_module_enabled ark
  assert_match "$(zsh -fc 'source ./ark.plugin.zsh; ark awake' 2>&1)" 'Le module awake est désactivé' }
test_config_file_sourced(){ mkdir -p $ARK_CONFIG_DIR; print 'ARK_TEST_VALUE=yes' > $ARK_CONFIG_DIR/config.zsh
  assert_eq "$(zsh -fc 'source ./ark.plugin.zsh; print $ARK_TEST_VALUE')" yes }
test_prefix_shows_subs() { ark_group g "G" "•"; ark_command g "multi one" "" "Un"; ark_command g "multi two" "" "Deux"
  local h=$(ark multi); assert_match "$h" 'ark multi one'; assert_match "$h" 'ark multi two' }
