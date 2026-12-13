# term: clear also wipes the scrollback (iTerm2 keeps the old screen otherwise)

test_clear_sequence()        { assert_eq "$(.ark.term.clear | od -An -c | tr -s ' ')" "$(printf '\e[H\e[2J\e[3J' | od -An -c | tr -s ' ')" }
test_ctrl_l_bound()          { assert_match "$(zsh -fic 'source ./ark.plugin.zsh; bindkey "^L"' 2>/dev/null)" '.ark.clear-screen' }
test_ctrl_l_widget_defined() { assert_match "$(zsh -fic 'source ./ark.plugin.zsh; zle -l' 2>/dev/null)" '.ark.clear-screen' }
test_clear_in_interactive()  { assert_eq "$(zsh -fic 'source ./ark.plugin.zsh; whence -w clear' 2>/dev/null)" 'clear: function' }
test_scripts_untouched()     { assert_eq "$(zsh -fc 'source ./ark.plugin.zsh; whence -w clear')" 'clear: command' }
test_disabled_module()       { mkdir -p $ARK_STATE_DIR; print term > $ARK_STATE_DIR/modules-disabled
  assert_eq "$(zsh -fic 'source ./ark.plugin.zsh; whence -w clear' 2>/dev/null)" 'clear: command' }
