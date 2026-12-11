# ui: colors, messages, questions, notifications

test_no_color_when_not_tty() { local o=$(ui_ok salut); assert_match "$o" salut; assert_eq "$(print -r -- $o | grep -c $'\e')" 0 }
test_no_color_env()          { local o=$(ARK_COLOR=always NO_COLOR=1 ui_ok x); assert_match "$o" x; assert_eq "$(print -r -- $o | grep -c $'\e')" 0 }
test_color_always()          { assert_match "$(ARK_COLOR=always ui_ok x)" $'\e[32m' }
test_ok_symbol()             { assert_match "$(ui_ok 'Prêt')" '✔ Prêt' }
test_err_goes_to_stderr()    { assert_eq "$(ui_err boom 2>/dev/null)" ""; assert_match "$(ui_err boom 2>&1)" '✖ boom' }
test_hint()                  { assert_match "$(ui_hint 'awake off')" '→ awake off' }
test_kv()                    { assert_match "$(ui_kv Reste '1 h 20')" '1 h 20' }
test_ask_keeps_default()     { local V=2h; assert_match "$(ui_ask V "Durée" <<< "" 2>&1)" '[2h]'; ui_ask V "Durée" <<< "" >/dev/null 2>&1; assert_eq "$V" 2h }
test_ask_sets_value()        { local V=2h; ui_ask V "Durée" <<< "45m" >/dev/null; assert_eq "$V" 45m }
test_confirm()               { assert_ok ui_confirm "Ok ?" <<< "o"; assert_ok ui_confirm "Ok ?" <<< "oui"; assert_fail ui_confirm "Ok ?" <<< "" }
test_menu_pick()             { ui_menu "Titre" "Retour" un deux <<< "2" >/dev/null; assert_eq "$REPLY" 2 }
test_menu_back_on_eof()      { ui_menu "Titre" "Retour" un deux < /dev/null >/dev/null; assert_eq "$REPLY" 0 }
test_notify_escapes_quotes() { ui_notify 'ark' 'il a dit "ok"'; assert_logged 'osascript'; assert_logged '\"ok\"' }
test_kv_aligns_accents()     { local a=$(ui_kv Écran x) b=$(ui_kv Depuis x); assert_eq "${#a}" "${#b}" }
