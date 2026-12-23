"""Starts VoiceMode without its transcript files.

VoiceMode always writes what was said to ~/.voicemode/logs/conversations and
has no setting to turn that off, so both writers are replaced here. If an
update renames them, this refuses to start instead of saving quietly.
"""
import sys

from voice_mode import heard
from voice_mode.conversation_logger import ConversationLogger
from voice_mode.mcp_launcher import main


def discard(*args, **kwargs):
    return {}


for owner, name in ((ConversationLogger, "log_utterance"), (heard, "append")):
    if not callable(getattr(owner, name, None)):
        sys.exit(f"voicemode-private: {name} not found, so transcripts can't be turned off")
    setattr(owner, name, discard)

if __name__ == "__main__" and "--check" not in sys.argv:
    main()
