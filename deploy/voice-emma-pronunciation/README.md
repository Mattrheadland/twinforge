# Emma pronunciation fix (Dec 1)

Matt kept Emma and asked for her mispronounced words to be fixed ("Ragin'" was "RAJ-in").
195 clips re-recorded with `tools/voice_fix.py`: same voice, speed, trim, loudness and 48k encoding
as `tools/voice_build.py`, only the fixed words change.

| Word | Was | Now |
|---|---|---|
| Ragin' | RAJ-in | RAY-jin |
| Bassford | BAYS-ford (guitar bass) | BASS-ford (the fish) |
| Remy | rih-MY | REM-ee |
| Rexlet | rix-LET | REX-let |
| Capt'n | "capt-n" | CAP-tən |
| Evolution II | "Evolution roman two" | "Evolution two" |
| count by 10s / 2s / 5s | "ten z" | "tens" |
| letter Z | zed | zee |

Fixed clips have NEW file names (sha1(key + "#p1")), so phones that cached an old clip fetch the new one.

## To ship
1. Copy `voice/emma/c/*.mp3` from here into gh-pages `voice/emma/c/` (add only; keep the old clips
   so older cached builds still speak).
2. Replace gh-pages `voice/emma/manifest.json` with the one here.
3. The game reads its bundled `godot/data/emma_manifest.json` (already updated on this branch) and the
   four board lines in `godot/board/assets/voice/` (already replaced), so a fresh web export is needed.
`changed.json` lists every key with its old and new clip name.
