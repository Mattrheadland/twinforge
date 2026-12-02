# Pip clips for the Pier card, shot 5 (Dec 2)

The Pier tester notes (Dec 2 20:40 UTC) change Pip's last line on the ch3 story card
(`godot/data/story.json`, base, Crookhook and Hunter runs) to "That's not William Bassford! The
real one sees everything that happens on this pier." and the Bassford run's to "Hey, that's your
Shadow Twin, Bassford! Let's pop it!". The board's Pip voice needs three new phrase clips ("Let's
pop it!" was already there). Recorded with `tools/char_voice_build.py` (locked Pip A, recipe
`pa3`, "Basford" respelling from tools/story_voice.gd). `godot/data/voice_pip.json` gets the
three keys and nothing else changes.

| Clip | Phrase |
|---|---|
| cc70643325 | That's not William Bassford! |
| 95ebddc2ec | The real one sees everything that happens on this pier. |
| 32c0d0d775 | Hey, that's your Shadow Twin, Bassford! (Bassford run) |

The old card phrases ("William Bassford lives here.", "He sees everything that happens on this
pier.", "Home sweet pier, Bassford!", "You see everything that happens here.") stay in the
manifest and on gh-pages; nothing plays them now.

## To ship
Copy `voice/pip/c/*.mp3` into gh-pages `voice/pip/c/` (add only), then a fresh web export.
