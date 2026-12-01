# Emma smoothness pass (Dec 1)

Matt's Nov 30 complaint: Emma sounded "very choppy and not smooth or fluent." Every spoken line was checked.

What was wrong: `tools/voice_build.py` trimmed each clip at a fixed level (0.012) on the raw model output.
That cut the soft start and the tail of most lines: the "n" of "ten", the "z" of "balls". About 5,900 of
9,442 clips were clipped. Loudness was already even, and no line had odd pauses inside it.

What changed (`tools/voice_rerecord.py`, same Kokoro voice bf_emma, speed 0.92, same loudness):
- every clip re-recorded with edges cut 50 dB under its own peak, plus room after the last sound
- a lone click the model leaves after some short words ("cup", "help", "fish") is cut
- 64 kbps (was 48) for cleaner s, f and th
- pronunciation table `tools/voice_fix.py`: Ragin', Bassford, Remy, Rexlet, Capt'n, Evolution II, 10s/2s/5s,
  letter Z (zee), plus "lives" and "yeah" for the story; `LINE_FIXES` reads "Evolution I" as "Evolution one"
- 216 new story and lock lines (from the story thread's key files), read from their on-screen text so commas pause
- 53 counting lines with Pip in place of Billy (the Billy clips stay for older builds)
- all 62 board lines in `godot/board/assets/voice/` replaced (43 from the new set, 19 board-only lines re-recorded)

Checked on all 9,711 clips: no clipped start or end (old set: 1,006 starts, 5,427 ends), voiced loudness
0.080 to 0.098 (target 0.085), peak under 0.81, no tail clicks, no errors.

Every clip has a NEW file name (sha1(key + "#p2")), so phones that cached an old clip fetch the new one.

## To ship
1. Merge branch `voice/emma-smooth-pages` into gh-pages (adds the 9,711 new clips to `voice/emma/c/`,
   deletes nothing, replaces `voice/emma/manifest.json`).
2. Merge this branch into port-next (bundled `godot/data/emma_manifest.json` and the board lines) and do a
   fresh web export. Keep /classic/ and the preview folders.
