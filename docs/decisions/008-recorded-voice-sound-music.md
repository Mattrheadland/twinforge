# 008: Recorded voice, sounds and music

## Context
Nov 28: the designer review listed audio as overhaul item 5: a recorded voice for every kid-facing
line, real hit, whoosh, crowd and menu sounds, and a proper track per world. Matt: "Do everything".
Until now everything was synthesized in code, and questions were read by the phone's own voice,
which on iPhones follows the Silent switch and sometimes never starts (006).

## Decision
- **Voice:** Emma (Kokoro-82M `bf_emma`, Apache 2.0), picked by Matt from three free samples.
  `scripts/voice-lines.mjs` lists every line the game can say; `tools/voice_build.py` records them
  offline into `public/voice/emma/` (1,119 clips, about 10 KB each). Questions without numbers are
  whole clips. Questions with many number combinations are joined at play time from recorded pieces
  (the words between numbers, plus every number 0 to 100 said level, asking and closing), planned by
  `src/audio/voice-key.js`. Clips play through the game's own audio, so they ignore the Silent switch
  like the music does, and the music dips under them. A line with any missing clip is read by the
  phone's voice instead (never a mix of voices in one line). The "Say it again" button replays.
- **New lines:** a short cheer after each right answer (gentler after a helped one), and battle calls:
  "Ready? Fight!", "Boss battle!", "Super move!", "Hang on!", "You win!", "Nice try! Let's go again!"
  (`src/audio/lines.js`). Audio only; no screen changes.
- **Sounds:** designed in layers by `tools/sfx_design.py` (revised 2026-11-28 after Matt asked for
  an upgrade): a sharp transient, a body between 300 Hz and 4 kHz so every sound carries on a phone
  speaker (the first version's booms and landings were almost all below 150 Hz, which phones can't
  play), a sub or sparkle layer, a short stereo room and a limiter. Hits use three CC0 Kenney
  recordings as layers and come in three takes picked at random. Plus a kids' crowd cheer made for
  the game (`tools/sfx_craft.py`). About 590 KB, loaded after the first tap. `tools/sfx_audit.py`
  measures loudness, punch and how much of each sound a phone can play. Character-specific move
  sounds stay synthesized for now.
- **Music:** the game's own tunes, unchanged, played on sampled instruments (GeneralUser GS through
  spessasynth_core) by `tools/music_render.mjs`, with a band chosen per world. Seamless loops, 110 to
  370 KB each, fetched one at a time when needed; the first few are fetched in the background.
- Every recorded sound has a synthesized fallback, so a missing file or slow network never means
  silence. `?synth` in the address plays the old audio, for comparing.
- Sources and licences: `docs/ASSET_RIGHTS.md` (SFX-designed, SFX-crafted, MUS-sampled, VOX-emma).

## Consequences
New question kinds need their lines recorded: rerun `node scripts/voice-lines.mjs > jobs.json` and
`tools/voice_build.py` (it records only what's new); `test/voice.test.mjs` fails if questions from
fresh seeds aren't covered. Until then those lines fall back to the phone voice.
The repo grows by about 15 MB of audio. None of it loads up front.
