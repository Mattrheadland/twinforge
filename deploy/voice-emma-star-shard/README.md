# Emma clip: "So we need every Star Shard." (Dec 2)

Wanda's Message (story card `lore_wanda`, base and the witch, payne and nightwing runs) now says
"So we need every Star Shard." (board-star-shard-wording-2026-12-02.md). One new phrase clip in
the current Emma recipe (bf_emma, speed 0.92, `tools/voice_rerecord.py` edges and loudness, 64 kbps,
name sha1(key + "#p2")), the same as every clip in the bundled manifest.

| Clip | Phrase |
|---|---|
| 034f1886aa | So we need every Star Shard. |

## To ship
1. Copy `voice/emma/c/034f1886aa.mp3` into gh-pages `voice/emma/c/` (add only).
2. Add `"so we need every star shard|.": "034f1886aa"` to gh-pages `voice/emma/manifest.json`
   (the bundled `godot/data/emma_manifest.json` on this branch already has it), then a fresh web export.
