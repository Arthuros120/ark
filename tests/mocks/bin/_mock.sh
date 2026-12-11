# Shared by the fake tools: log each call to $MOCK_LOG.
mock_log() { [ -n "${MOCK_LOG:-}" ] && printf '%s %s\n' "$(basename "$0")" "$*" >> "$MOCK_LOG"; return 0; }
