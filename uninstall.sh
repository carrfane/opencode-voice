#!/bin/bash
# Removes the voice setup. Homebrew tools are kept, as other apps may use them.
set -euo pipefail

export PATH="$HOME/.local/bin:$PATH"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"

# Shows what will be removed and asks first, unless run with --yes.
voicemode uninstall --remove-all-data "$@"
rm -f "$HOME/.voicemode/bin/voicemode-private" "$CONFIG_DIR/commands/voice.md"
rmdir "$HOME/.voicemode/bin" "$HOME/.voicemode/services" "$HOME/.voicemode" 2>/dev/null || true

cat <<EOF

Last step: delete the "voicemode" entry under "mcp" > "servers" in your
OpenCode settings, in $CONFIG_DIR
EOF
