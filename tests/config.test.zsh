# config: declared settings, questions, ark config

demo_module() { ark_cfg ARK_T 2h "Durée"; ark_hook_config_demo() { ark_ask_value ARK_T "Durée" }; ARK_ALL_MODULES+=(demo) }

test_default_applies()     { ark_cfg ARK_T 2h "c"; assert_eq "$ARK_T" 2h }
test_existing_value_wins() { ARK_T=45m; ark_cfg ARK_T 2h "c"; assert_eq "$ARK_T" 45m }
test_save_and_reload()     { ark_cfg ARK_T 2h "Durée"; ARK_T="1h30 x"; .ark.config.save
  assert_match "$(<$ARK_CONFIG_DIR/config.zsh)" '# Durée'; unset ARK_T; source $ARK_CONFIG_DIR/config.zsh; assert_eq "$ARK_T" "1h30 x" }
test_ask_choice()          { ARK_C=podman; ark_ask_choice ARK_C "Moteur" podman colima <<< "2" >/dev/null; assert_eq "$ARK_C" colima }
test_ask_choice_keep()     { ARK_C=podman; ark_ask_choice ARK_C "Moteur" podman colima <<< "" >/dev/null; assert_eq "$ARK_C" podman }
test_ask_yesno()           { ARK_Y=0; ark_ask_yesno ARK_Y "Écran ?" <<< "o" >/dev/null; assert_eq "$ARK_Y" 1
  ark_ask_yesno ARK_Y "Écran ?" <<< "n" >/dev/null; assert_eq "$ARK_Y" 0
  ARK_Y=1; ark_ask_yesno ARK_Y "Écran ?" <<< "" >/dev/null; assert_eq "$ARK_Y" 1 }
test_run_cancel_restores() { demo_module; .ark.config.run <<< $'45m\nn' >/dev/null; assert_eq "$ARK_T" 2h; assert_no_file $ARK_CONFIG_DIR/config.zsh }
test_run_confirm_saves()   { demo_module; local out=$(.ark.config.run <<< $'45m\no'); assert_match "$out" '2h → 45m'
  assert_match "$(<$ARK_CONFIG_DIR/config.zsh)" "ARK_T=45m" }
test_run_no_change()       { demo_module; assert_match "$(.ark.config.run <<< $'\n')" "Rien n'a changé"; assert_no_file $ARK_CONFIG_DIR/config.zsh }
test_run_skips_disabled()  { demo_module; mkdir -p $ARK_STATE_DIR; print demo > $ARK_STATE_DIR/modules-disabled
  assert_match "$(.ark.config.run < /dev/null)" "Rien n'a changé" }
