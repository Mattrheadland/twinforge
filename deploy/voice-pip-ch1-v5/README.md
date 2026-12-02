# Pip clips for the Chapter 1 v5 story card (Dec 2)

Script v5 changed three Under the Bed lines (shots 2, 3 and 6). The ch1 story card
(`godot/data/story.json`, base and Remy run) now says them, so the board's own Pip voice needs
five new phrase clips. Recorded with `tools/char_voice_build.py` (locked Pip A, recipe `pa3`,
"round 3 A little star"); keys from `godot/tools/char_voice_story.gd`, only the missing ones.
`godot/data/voice_pip.json` gets the five new keys and nothing else changes.

| Clip | Phrase |
|---|---|
| b9cc0a1154 | Shadow Twins! |
| 1186017c30 | Gloomy copies! |
| f4e10f9c8d | Remember our shadows getting sucked away? |
| 137d27becf | Somebody's turning them into copies. |
| 2dc5c5059c | Each one fills up the Forge Star. |

## To ship (with the new opening, not before)
1. Copy `voice/pip/c/*.mp3` from here into gh-pages `voice/pip/c/` (add only; keep the old clips).
2. A fresh web export picks up the bundled `godot/data/voice_pip.json`.
