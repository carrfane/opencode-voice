#!/bin/bash
# Sets up private, on-device voice conversations for OpenCode.
# Safe to run again: finished steps are skipped and settings are re-applied.
set -euo pipefail

VOICEMODE_VERSION="9.3.0"
WHISPER_VERSION="v1.9.6"
WHISPER_MODEL="large-v3-turbo"
KOKORO_VERSION="v0.2.4"

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
VM_DIR="$HOME/.voicemode"
WHISPER_DIR="$VM_DIR/services/whisper"
KOKORO_DIR="$VM_DIR/services/kokoro"
WHISPER_START="$WHISPER_DIR/bin/start-whisper-server.sh"
KOKORO_START="$KOKORO_DIR/start-gpu_mac.sh"
ENV_FILE="$VM_DIR/voicemode.env"
LAUNCHER="$VM_DIR/bin/voicemode-private"
COMMAND_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/opencode/commands/voice.md"
AGENTS_DIR="$HOME/Library/LaunchAgents"
export PATH="$HOME/.local/bin:$PATH"

step() { printf '\n==> %s\n' "$*"; }
fail() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

# The installers leave both services listening on every network interface.
limit_to_this_mac() {
  local script="$1"
  [ -f "$script" ] || fail "Missing start script: $script"
  sed -i '' 's/--host 0\.0\.0\.0/--host 127.0.0.1/g' "$script"
  if grep -q '0\.0\.0\.0' "$script" || ! grep -q -- '--host 127\.0\.0\.1' "$script"; then
    fail "Could not limit $script to this Mac, so nothing was started."
  fi
}

stop_service() {
  launchctl bootout "gui/$UID/com.voicemode.$1" 2>/dev/null || true
}

start_service() {
  local name="$1" port="$2" plist="$AGENTS_DIR/com.voicemode.$1.plist" i
  [ -f "$plist" ] || fail "Missing startup file: $plist"
  for i in $(seq 1 30); do
    launchctl print "gui/$UID/com.voicemode.$name" >/dev/null 2>&1 || break
    sleep 1
  done
  launchctl bootstrap "gui/$UID" "$plist"
  # The first Kokoro start downloads its voice model, so allow 10 minutes.
  for i in $(seq 1 300); do
    curl -sf "http://127.0.0.1:$port/health" >/dev/null 2>&1 && break
    [ "$i" -lt 300 ] || fail "$name did not start. See $VM_DIR/logs/$name"
    sleep 2
  done
  if lsof -nP -iTCP:"$port" -sTCP:LISTEN | tail -n +2 | grep -vq '127\.0\.0\.1:'; then
    stop_service "$name"
    fail "$name was reachable from the network, so it was stopped."
  fi
}

step "Checking this Mac"
[ "$(uname -s)" = "Darwin" ] && [ "$(uname -m)" = "arm64" ] || fail "This needs an Apple Silicon Mac."
xcode-select -p >/dev/null 2>&1 || fail "Run 'xcode-select --install' first, then try again."
command -v brew >/dev/null || fail "Install Homebrew first: https://brew.sh"
command -v opencode >/dev/null || fail "Install OpenCode first: https://opencode.ai"
opencode --version | grep -qE '(^|[^0-9.])2\.' || fail "This needs OpenCode 2. Run 'opencode upgrade' first."

step "Installing tools"
for formula in portaudio cmake ffmpeg; do
  brew list --versions "$formula" >/dev/null 2>&1 || brew install "$formula"
done
command -v uv >/dev/null || brew install uv
uv tool install "voice-mode==$VOICEMODE_VERSION"

step "Installing Whisper (speech to text, a large download)"
if [ -x "$WHISPER_DIR/build/bin/whisper-server" ] && [ -f "$WHISPER_DIR/models/ggml-$WHISPER_MODEL.bin" ]; then
  echo "Already installed."
else
  voicemode whisper service install --version "$WHISPER_VERSION" --model "$WHISPER_MODEL" --no-auto-enable
fi
stop_service whisper
limit_to_this_mac "$WHISPER_START"

step "Installing Kokoro (text to speech)"
if [ -d "$KOKORO_DIR/.venv" ] && [ -f "$KOKORO_START" ]; then
  echo "Already installed."
else
  voicemode kokoro install --version "$KOKORO_VERSION" --no-auto-enable
fi
stop_service kokoro
limit_to_this_mac "$KOKORO_START"
# Kokoro logs every sentence it speaks, so drop the server's output.
sed -i '' -E '/uvicorn api\.src\.main:app/ s|( >/dev/null 2>&1)?$| >/dev/null 2>\&1|' "$KOKORO_START"
grep -q 'uvicorn api\.src\.main:app.* >/dev/null 2>&1$' "$KOKORO_START" || fail "Could not turn off Kokoro's log."

step "Applying private settings"
[ -f "$ENV_FILE" ] || (umask 077 && mkdir -p "$VM_DIR" && touch "$ENV_FILE")
while IFS= read -r line; do
  case "$line" in VOICEMODE_*=*) sed -i '' "/^${line%%=*}=/d" "$ENV_FILE" ;; esac
done < "$REPO_DIR/files/private.env"
sed -i '' '/^# opencode-voice:/d' "$ENV_FILE"
cat "$REPO_DIR/files/private.env" >> "$ENV_FILE"

mkdir -p "$(dirname "$LAUNCHER")"
{ echo "#!$(uv tool dir)/voice-mode/bin/python"; cat "$REPO_DIR/files/voicemode-private.py"; } > "$LAUNCHER"
chmod 755 "$LAUNCHER"
"$LAUNCHER" --check || fail "This VoiceMode version can't be stopped from saving transcripts."

step "Starting services"
start_service whisper 2022
start_service kokoro 8880

step "Testing speech in both directions"
TEST_DIR="$(mktemp -d)"
trap 'rm -rf "$TEST_DIR"' EXIT
curl -sf --max-time 120 http://127.0.0.1:8880/v1/audio/speech -H 'Content-Type: application/json' \
  -d '{"model":"tts-1","voice":"af_sky","input":"The voice setup is working.","response_format":"wav"}' \
  -o "$TEST_DIR/test.wav" || fail "Kokoro could not speak."
HEARD="$(curl -sf --max-time 120 http://127.0.0.1:2022/v1/audio/transcriptions \
  -F "file=@$TEST_DIR/test.wav" -F model=whisper-1 -F response_format=json)" || fail "Whisper could not listen."
echo "$HEARD" | grep -qi "working" || fail "Whisper misheard the test sentence: $HEARD"
echo "Speaking and listening both work."

step "Connecting OpenCode"
opencode mcp add voicemode --global -- "$LAUNCHER"
mkdir -p "$(dirname "$COMMAND_FILE")"
if [ -f "$COMMAND_FILE" ] && ! cmp -s "$REPO_DIR/files/voice.md" "$COMMAND_FILE"; then
  cp "$COMMAND_FILE" "$COMMAND_FILE.backup"
  echo "Your previous /voice command was kept as $COMMAND_FILE.backup"
fi
cp "$REPO_DIR/files/voice.md" "$COMMAND_FILE"

cat <<'EOF'

Done. In OpenCode, type /reload once, then /voice followed by a topic.
Allow microphone access if macOS asks.
EOF
