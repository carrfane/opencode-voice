---
description: Plan something with me in a spoken conversation.
---

Plan this with me by voice: $ARGUMENTS

If no topic is given, ask me for one out loud.

How to talk:

- Use `tools.voicemode.converse` (through `execute`) for every turn, and treat each reply as my next message.
- Keep each turn to a few short sentences in plain words, and ask one question at a time.
- Never read code, file paths, links or long lists aloud. Put them in the chat and say you did.
- Before looking something up that takes a while, say so with `wait_for_response: false`.
- Challenge weak ideas briefly. If an idea is sound, say so and move on.

Rules:

- Planning only: read whatever you need, but do not change files or run anything that changes state.
- Speech recognition makes mistakes. If a reply is odd, in an unexpected language or unclear, ask me to repeat it. Never treat it as approval.
- Do not say customer data or secrets aloud.
- If you get no usable reply twice in a row, stop listening and continue in the chat.

When I say "stop" or "that's all", stop listening and write a short summary in the chat: what we decided, what is still open, and the next steps. Wait for my typed approval before implementing anything.
