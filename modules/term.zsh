# modules/term.zsh — Terminal comfort: clear really clears.
#
# macOS `clear` sends ESC[3J (erase scrollback) BEFORE ESC[H ESC[2J (erase
# screen). iTerm2 moves the erased screen into the scrollback, so the old
# content is still there when scrolling up. Sending ESC[3J last fixes it, for
# `clear` and for Ctrl-L. Interactive shells only: scripts keep /usr/bin/clear.

.ark.term.clear() { printf '\e[H\e[2J\e[3J' }

# Ctrl-L: run the current clear-screen widget (possibly wrapped by
# syntax-highlighting plugins), then wipe the scrollback it just filled.
.ark.term.clear-screen() {
  zle clear-screen
  printf '\e[3J' > /dev/tty
}

if [[ -o interactive ]]; then
  clear() { .ark.term.clear }
  zle -N .ark.clear-screen .ark.term.clear-screen
  bindkey '^L' .ark.clear-screen
fi
