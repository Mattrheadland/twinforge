# Pip clips for the Chapter 1 v5 story card (Dec 2)

Script v5 changed three Under the Bed lines (shots 2, 3 and 6; shot 6 changed again later on Dec 2). The ch1 story card
(`godot/data/story.json`, base and Remy run) now says them, so the board's own Pip voice needs
new phrase clips. Recorded with `tools/char_voice_build.py` (locked Pip A, recipe `pa3`,
"round 3 A little star"); keys from `godot/tools/char_voice_story.gd`, only the missing ones.
`godot/data/voice_pip.json` gets the new keys and nothing else changes.

| Clip | Phrase |
|---|---|
| b9cc0a1154 | Shadow Twins! |
| 1186017c30 | Gloomy copies! |
| f4e10f9c8d | Remember our shadows getting sucked away? |
| 137d27becf | Somebody's turning them into copies. |
| 2dc5c5059c | Each one fills up the Forge Star. (shot 6's first v5 wording; no longer spoken, harmless) |
| d8756592ba | Every Star Shard fills up the Forge Star. |
| 7027ad688f | Pop the boss, and it lets go of the rest. |

## To ship (with the new opening, not before)
1. Copy `voice/pip/c/*.mp3` from here into gh-pages `voice/pip/c/` (add only; keep the old clips).
2. A fresh web export picks up the bundled `godot/data/voice_pip.json`.
