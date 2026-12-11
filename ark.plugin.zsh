# ark — personal zsh toolkit. Entry point (oh-my-zsh, antidote, zinit or `source`).
#
# Load order: config file, lib/, then every enabled module. Nothing here
# may fork a process or touch the network: it runs at every shell start.

[[ -n ${ARK_DISABLE:-} ]] && return 0

typeset -g ARK_HOME=${${(%):-%x}:A:h}
: ${ARK_CONFIG_DIR:=${XDG_CONFIG_HOME:-$HOME/.config}/ark}
: ${ARK_STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/ark}
typeset -g ARK_CONFIG_DIR ARK_STATE_DIR ARK_VERSION=
read -r ARK_VERSION < "$ARK_HOME/VERSION"

# Completion: _ark lives next to this file
(( ${fpath[(Ie)$ARK_HOME]} )) || fpath=("$ARK_HOME" $fpath)

[[ -r $ARK_CONFIG_DIR/config.zsh ]] && source "$ARK_CONFIG_DIR/config.zsh"

source "$ARK_HOME/lib/ui.zsh"
source "$ARK_HOME/lib/core.zsh"
source "$ARK_HOME/lib/config.zsh"

() {
  local m
  for m in $ARK_ALL_MODULES; do
    ark_module_enabled $m && [[ -r $ARK_HOME/modules/$m.zsh ]] && source "$ARK_HOME/modules/$m.zsh"
  done
}
