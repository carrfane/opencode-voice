# OpenCode voice

Plan work with OpenCode by talking. Speech is processed on your Mac, so it
costs nothing extra: you only use tokens for the text, as when you type.

- **Installing it yourself?** Follow [Install](#install).
- **Want your AI assistant to do it?** Give it this link and say: "Install this
  by following the section for AI assistants in the README."

## Install

You need:

- An Apple Silicon Mac with about 7 GB of free disk space
- Apple's command line tools (`xcode-select --install`)
- [Homebrew](https://brew.sh)
- OpenCode 2 (`opencode --version`)

```bash
git clone https://github.com/carrfane/opencode-voice.git
cd opencode-voice
./install.sh
```

It took about 7 minutes on a fast connection. When it prints `Done`, type
`/reload` in OpenCode. Allow microphone access if macOS asks.

## Use

```
/voice plan the new refund flow
```

Wait for the beep, then talk. Your turn ends after about 2 seconds of silence.
Say "stop" to finish and get a written summary. Nothing is built until you
approve it in writing.

Start in a fresh session: each spoken turn rereads the whole conversation.

VoiceMode adds a few commands of its own:

| Command | When to use it |
|---|---|
| `/voice` | Planning by talking. Use this one. |
| `/voicemode:whisper restart` | It can't hear you |
| `/voicemode:kokoro restart` | You can't hear it |
| `/voicemode:converse` | Best avoided: a voice chat without the planning-only rules |
| `/voicemode:release-notes` | What's new in VoiceMode |

Don't use the Whisper or Kokoro commands with `install` or `enable`, as that
can undo the privacy settings.

## Privacy

- Your audio stays on your Mac. Recordings and voice transcripts are not saved.
- **What you say still becomes text in OpenCode**, is sent to your AI provider
  and stays in your OpenCode history, as if you had typed it.
- Don't say customer details or passwords, and don't use it during calls: it
  can pick up other people.
- The voice services can't be reached from your network.

## Good to know

- Both voice services start at login and stay running.
- **Don't update VoiceMode, Whisper or Kokoro yourself.** That can undo the
  privacy settings. Run `git pull` and `./install.sh` here instead.
- It understands many languages, but may guess the wrong one from a short or
  quiet reply. To fix one language, set `VOICEMODE_WHISPER_LANGUAGE=en` (or
  `es`, ...) in `~/.voicemode/voicemode.env`, then type `/reload`. Running the
  installer again sets it back to `auto`.

## If something goes wrong

| Problem | Try |
|---|---|
| It can't hear you, or replies with odd words like "you" | In System Settings > Sound > Input, pick your microphone and raise the input volume to 50 or more. Video calls can lower it |
| It still can't hear you | Allow your terminal or OpenCode in System Settings > Privacy & Security > Microphone |
| `/voice` is missing | Type `/reload` in OpenCode |
| Anything else | Run `./install.sh` again. It is safe to repeat |

## Remove

```bash
./uninstall.sh
```

It shows what it will delete and asks first. This includes all VoiceMode data
and settings, even from before you used this installer.

## For AI assistants

Follow these steps when asked to install this. Explain what will be installed
and get the user's approval before running anything.

1. **Check the requirements.** Don't install missing ones without asking.

   ```bash
   uname -sm                  # must be: Darwin arm64
   xcode-select -p            # must print a path
   command -v brew opencode   # must print both
   opencode --version         # must be 2.x
   df -h ~                    # about 7 GB free
   ```

2. **Check for an existing setup.** If `~/.voicemode` exists, tell the user.
   The installer keeps an existing Whisper or Kokoro, replaces the settings
   listed in `files/private.env`, and restarts both services.

3. **Run `./install.sh` from the repo folder.** Downloads can take many
   minutes, so run it in the background or with a long timeout. It needs no
   input. Success is exit code 0 and `Done.` near the end. On failure, it
   prints a line starting with `ERROR:`. Fix that cause and run it again.

4. **Verify the result.**

   ```bash
   lsof -nP -iTCP:2022 -iTCP:8880 -sTCP:LISTEN   # both on 127.0.0.1, never *
   opencode mcp list                             # voicemode connected
   ~/.voicemode/bin/voicemode-private --check    # exit code 0
   ```

5. **Hand over to the user.** Ask them to type `/reload`, then `/voice`. Don't
   turn on the microphone yourself: they may be in a call.

Rules:

- Don't work around a failed privacy check. The installer stops on purpose if
  a service is open to the network or transcripts can't be turned off.
- Don't change `0.0.0.0` handling, pinned versions or `files/private.env` to
  get past an error. Report it instead.
- Don't run `voicemode ... install`, `voicemode ... enable` or
  `uv tool upgrade voice-mode`.
- Don't print the user's OpenCode settings: they may contain secrets.
- `uninstall.sh` deletes all VoiceMode data. Run it only when asked, and show
  the user `voicemode uninstall --remove-all-data --dry-run` first. It asks for
  confirmation, so pass `--yes` only after they agree. Then remove only the
  `mcp.servers.voicemode` entry from their OpenCode settings.

| File | What it does |
|---|---|
| `install.sh` | Installs, applies privacy settings, tests and connects OpenCode |
| `uninstall.sh` | Removes everything except Homebrew tools and the settings entry |
| `files/private.env` | Settings added to `~/.voicemode/voicemode.env` |
| `files/voicemode-private.py` | Starts VoiceMode with its transcript files turned off |
| `files/voice.md` | The `/voice` command |

## License

[MIT](LICENSE). VoiceMode, Whisper and Kokoro are separate projects with their own
licenses.
