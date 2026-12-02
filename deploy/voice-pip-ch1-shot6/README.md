# Pip clips for Under the Bed shot 6, the boss-shard line (Dec 2)

Script v5 shot 6 ships with the Forge Star meter (v69): "Every Star Shard fills up the Forge Star.
Pop the boss, and it lets go of the rest. Let's go!" The ch1 story card (`godot/data/story.json`,
base and Remy run) says it, so the board's Pip voice needs two new phrase clips ("Let's go!" was
already there). Recorded with `tools/char_voice_build.py` (locked Pip A, recipe `pa3`);
Plus Pip's "So we need every Star Shard." on Wanda's Message.
`godot/data/voice_pip.json` gets the three keys and nothing else changes.

| Clip | Phrase |
|---|---|
| d8756592ba | Every Star Shard fills up the Forge Star. |
| 7027ad688f | Pop the boss, and it lets go of the rest. |
| 9cfdced43c | So we need every Star Shard. (Pip's line on the Wanda's Message card, `lore_wanda`, all runs) |

## To ship
Copy `voice/pip/c/*.mp3` into gh-pages `voice/pip/c/` (add only), then a fresh web export.
