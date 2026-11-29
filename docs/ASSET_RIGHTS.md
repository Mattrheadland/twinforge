# Asset rights register

Where every generated or imported asset came from, what its terms allow, and who said yes. Reviewed 2026-11-28 against the files in the repo, git history and the tools' published terms (sources in section 4). The previous version (2026-10-17) had 32 rows and 42 UNKNOWN cells. This one has no UNKNOWN left. Every row is either **cleared** with its source, or **open** with the reason and what would close it.

**Short version:** everything is fine for family play. Before the game is shared outside the family, three things need a decision (section 5): the eight Hunyuan models, the six toys drawn from real toy photos, and Matt's sign-off.

## 1. Rules

1. **Every generated asset gets an entry.** That means every image, GLB model, audio file, texture and generated sound or music track, whether made by an outside tool, by in-game code, or imported by hand. A set of files made in one request may share one entry if the entry lists each file.
2. **Commits are authored as Matt Headland.** Asset commits, and any commit that adds or changes a register entry, use that author.
3. **Reference images are for body shape only.** Outfits and colours follow the official poster (`docs/art/official-poster.png`). The two exceptions are recorded in `docs/HANDOFF.md`: Ragin' Rockfish stays the silver striped bass mech, and Commander Payne is a space villain.
4. **Nothing about children or real people goes into the repo or to outside tools.** No names, photos, ages or other personal data. Prompts are written as product descriptions only. The player's name is typed by a grown-up on the device and stays there.
5. **A status is cleared only when its terms have been read and the source is recorded.** Anything not yet confirmed is marked **open** with the reason.
6. **Approval is recorded by name.** "Approved by" holds the person who said yes and where (file, PR, date). Being the commit author is not approval.

## 2. Status words

- **Cleared (own work):** made by the game's own code, scripts or renders. Matt owns it. The repo has no licence file, so nobody else gets rights to it.
- **Cleared (OpenAI terms):** made with Astra, the image assistant run in ChatGPT (`docs/HANDOFF.md` records that the Astra images are made and downloaded in ChatGPT). OpenAI's Terms of Use say the user owns Output and assign OpenAI's rights in it to the user, with no ban on commercial use (section 4).
- **Cleared (open licence):** taken from or made with free material whose licence (CC0, Apache 2.0 or the SoundFont licence named in the row) allows any use, commercial included. The source and licence are in the row and section 4.
- **Open:** usable for family play, but not cleared for sharing outside the family. The row says why and what closes it.

## 3. Register

### 3a. 3D models (Hunyuan 3D, GLB), shipped

Made on the Hunyuan 3D website (free tier, Oct 2026, per `docs/ASSET_PIPELINE.md`) from the split turnaround views in `assets/characters/<id>/views/`.

All eight share one status. **Licence:** open. Tencent's published Hunyuan 3D licence says "Tencent claims no rights in Outputs You generate", so Matt owns the models. That licence does not apply in the EU, UK or South Korea, and outputs may not be used or distributed there. The hosted website's own terms page only loads with JavaScript and could not be read, so whether it adds anything is not confirmed. **Commercial use:** allowed by the published licence below 1 million monthly users, inside its territory; hosted-site terms not confirmed. **What closes it:** read the terms shown on the Hunyuan 3D site while signed in, or replace the models before any public sharing (planned anyway: own original characters long term).

| Entry | Asset path | What it is | Date | Source | Status | Approved by |
|---|---|---|---|---|---|---|
| MOD-battle-rex | `assets/models/battle-rex/battle-rex.glb` | Battle Rex toy model | 2026-10-14 (937eeb8) | Image-to-3D from its views | Open (see above), plus the 3b real-toy note | Not recorded |
| MOD-young-arthur | `assets/models/young-arthur/young-arthur.glb` | Young Arthur toy model | 2026-10-14 (937eeb8) | Image-to-3D from its views | Open (see above), plus the 3b real-toy note | Not recorded |
| MOD-ragin-rockfish | `assets/models/ragin-rockfish/ragin-rockfish.glb` | Ragin' Rockfish, silver striped bass mech | 2026-10-14 (937eeb8) | Image-to-3D from its views | Open (see above), plus the 3b real-toy note | Not recorded |
| MOD-spooky-tree | `assets/models/spooky-tree/spooky-tree.glb` | Spooky Tree toy model | 2026-10-14 (937eeb8) | Image-to-3D from its views | Open (see above), plus the 3b real-toy note | Not recorded |
| MOD-remy-roo | `assets/models/remy-roo/remy-roo.glb` | Remy Roo toy model | 2026-10-14 (937eeb8) | Image-to-3D from its views | Open (see above), plus the 3b real-toy note | Not recorded |
| MOD-billy-bass | `assets/models/billy-bass/billy-bass.glb` | Billy Bass toy model | 2026-10-14 (937eeb8) | Image-to-3D from its views | Open (see above), plus the 3b real-toy and name notes | Not recorded |
| MOD-wanda-wickwhistle | `assets/models/wanda-wickwhistle/wanda-wickwhistle.glb` | Wanda Wickwhistle, original character | 2026-10-14 (937eeb8) | Image-to-3D from its views | Open (see above) | Not recorded |
| MOD-czernobog | `assets/models/czernobog/czernobog.glb` | Czernobog, original night creature | 2026-10-14 (937eeb8) | Image-to-3D from its views | Open (see above) | Not recorded |

### 3b. Character sheets (turnarounds, faces, views), source art, not shipped

| Entry | Asset path | What it is | Date | Source | Status | Approved by |
|---|---|---|---|---|---|---|
| CHR-original-8 | `assets/characters/{battle-rex,spooky-tree,ragin-rockfish,young-arthur,remy-roo,billy-bass}/` | Painted sheets for the six toys drawn from real toys | 2026-10-14 (937eeb8) | Astra, from photos of the real toys (photos kept out of the repo) | **Open.** Astra's terms are cleared (OpenAI terms), but a sheet copied from a store-bought toy can carry that toy maker's design and trademark rights, which OpenAI's terms don't clear. Fine for family play. **Closes when** Matt confirms which of the six are store-bought branded toys; those get redesigned or renamed before public sharing. "Billy Bass" is close to an existing toy's trademark; the `design/bassford-names` branch already has a rename | Not recorded |
| CHR-wanda | `assets/characters/wanda-wickwhistle/` | Wanda Wickwhistle sheets, original | 2026-10-14 (937eeb8) | Astra, from `docs/ASTRA_REQUESTS.md` | Cleared (OpenAI terms) | Not recorded |
| CHR-czernobog | `assets/characters/czernobog/` | Czernobog sheets, original | 2026-10-14 (937eeb8) | Astra, from `docs/ASTRA_REQUESTS.md` | Cleared (OpenAI terms) | Not recorded |
| CHR-new-four-painted | `assets/characters/{capn-crookhook,jack-knife,big-bad-wolfgang,commander-payne}/*-turnaround.png`, `*-faces.png` | Painted sheets for the four new toys | 2026-10-15 (cd3b932, 3f03b4c) | Astra, from `docs/ASTRA_REQUESTS_NEW_FOUR.md` | Cleared (OpenAI terms) | Not recorded |
| CHR-new-four-concept | `assets/characters/{...four}/*-concept.png` | Renders of the game's own rigs | 2026-10-15 (cd3b932) | Game code (`src/render3d/villain-rigs.js`) | Cleared (own work) | Not recorded |
| CHR-new-four-moves-palette | `assets/characters/{...four}/*-moves.png`, `*-palette.png` | Move sheets and palettes | 2026-10-14 (d80fb43) | Renders of the game's own rigs, laid out in a Claude Code session (checked by eye 2026-11-28: game toon look, Billy Bass model as the target) | Cleared (own work). The Billy Bass in the frame follows MOD-billy-bass | Not recorded |
| CHR-roster-lineup | `assets/characters/roster-lineup.png` | Lineup of the twelve toys | 2026-10-14 (d80fb43) | Composite of the game's renders and model views (checked by eye 2026-11-28) | Cleared (own work). Each toy in it keeps its own row's status | Not recorded |
| CHR-views | `assets/characters/*/views/*.png` | Views cut from each turnaround | 2026-10-14 | `scripts/split-turnaround.py` | Follows its source sheet | Not recorded |

### 3c. Effects and UI sheets

| Entry | Asset path | What it is | Date | Source | Status | Approved by |
|---|---|---|---|---|---|---|
| FX-sheet-1 | `assets/ui/fx-sheet-1-battle-effects.png`, shipped as `public/ui/fx-*.png` (16 sprites) | Battle effect sprites | 2026-10-14 (937eeb8, 9985835) | Astra (`scripts/build-ui.py` names it as Astra's sheet) | Cleared (OpenAI terms) | Not recorded |
| UI-sheet-2 | `assets/ui/ui-sheet-2-menu-pieces.png` | Menu pieces; not used, not shipped | 2026-10-14 (937eeb8) | Astra (same magenta-sheet request, `docs/ASSETS.md`) | Cleared (OpenAI terms) | Not recorded |
| UI-sheet-3 | `assets/ui/ui-sheet-3-transitions.png` | Transition art; not used | 2026-10-14 (937eeb8) | Astra (`scripts/build-ui.py`) | Cleared (OpenAI terms). Its four unused cut-outs (`public/ui/tr-*.jpg`) were **removed** from the shipped files on 2026-11-28; nothing in the game loaded them | Not recorded |

### 3d. Arenas

Backdrops, floors and props are Astra output, cut by `scripts/build-arenas.py` into `public/arenas/<id>/` (shipped).

| Entry | Asset path | What it is | Date | Source | Status | Approved by |
|---|---|---|---|---|---|---|
| ARN-bog-shack | `assets/arenas/bog-shack/*`, `public/arenas/bog-shack/*` | Pondside cabin | 2026-10-14 (937eeb8); floor 2026-10-15 (f4dc09d) | Astra | Cleared (OpenAI terms) | Not recorded |
| ARN-castle | `assets/arenas/castle/*`, `public/arenas/castle/*` | Courtyard | 2026-10-14 (937eeb8) | Astra | Cleared (OpenAI terms) | Not recorded |
| ARN-fishing-pier | `assets/arenas/fishing-pier/*`, `public/arenas/fishing-pier/*` | Sunny bay pier | 2026-10-14 (937eeb8) | Astra | Cleared (OpenAI terms) | Not recorded |
| ARN-haunted-forest | `assets/arenas/haunted-forest/*`, `public/arenas/haunted-forest/*` | Moonlit forest | 2026-10-14 (937eeb8) | Astra | Cleared (OpenAI terms) | Not recorded |
| ARN-skull-cove | `assets/arenas/skull-cove/*.png`, `public/arenas/skull-cove/*` | Pirate cove | 2026-10-15 (0acac77) | Astra | Cleared (OpenAI terms) | Not recorded |
| ARN-pumpkin-patch | `assets/arenas/pumpkin-patch/*.png`, `public/arenas/pumpkin-patch/*` | Midnight Pumpkin Patch | 2026-10-15 (0acac77) | Astra | Cleared (OpenAI terms) | Not recorded |
| ARN-grandmas-woods | `assets/arenas/grandmas-woods/*.png`, `public/arenas/grandmas-woods/*` | Grandma's Woods | 2026-10-15 (5543164) | Astra | Cleared (OpenAI terms) | Not recorded |
| ARN-star-bridge | `assets/arenas/star-bridge/*.png`, `public/arenas/star-bridge/*` | Star Fortress Bridge | 2026-10-15 (85f1521) | Astra | Cleared (OpenAI terms) | Not recorded |
| ARN-new-four-mockups | `assets/arenas/{skull-cove,pumpkin-patch,grandmas-woods,star-bridge}/` (`ARENA.md`, `*-mockup-*.png`) | Layout mockups, not game art | 2026-10-14 (d80fb43) | Renders of the game's own rigs and a code-built set, written up in a Claude Code session (checked by eye 2026-11-28) | Cleared (own work). The Billy Bass in the fighter mockups follows MOD-billy-bass | Not recorded |
| ARN-bedroom-card | `public/arenas/bedroom/backdrop.jpg` (shipped) | Picker card for the Bedroom arena | 2026-10-14 (dd33cf8) | Render of the code-built room (`src/render3d/room.js`; checked by eye 2026-11-28) | Cleared (own work). New row 2026-11-28 | Not recorded |

### 3e. Sounds and music, synthesized, no audio files

| Entry | Asset path | What it is | Date | Source | Status | Approved by |
|---|---|---|---|---|---|---|
| SFX-core | `src/audio/audio.js` (SFX table) | Sound effects | Code history | `src/audio/synth.js` | Cleared (own work) | Not recorded |
| SFX-new-four | `src/audio/audio.js` (20 effects) | Sounds for the new four | 2026-10-15 | Game code, from the lore files' sound notes | Cleared (own work) | Matt's verdict pending (`docs/HANDOFF.md`) |
| MUS-round-2 | `src/audio/music.js` | Title, battle, boss, board, victory and arena tracks | 2026-10-15 | Written by hand in code | Cleared (own work) | Matt heard round 2 and liked it (`docs/HANDOFF.md`, 2026-10-15); not a formal sign-off |
| MUS-czernobog-and-arena | `src/audio/music.js` | Czernobog and four newest arena tracks | 2026-10-15 | Written in code in the idiom of Mussorgsky's *Night on Bald Mountain* (1867, public domain); the 1940 film arrangement is not copied | Cleared (own work on a public-domain idea) | Matt's OK pending (`docs/HANDOFF.md`) |

### 3f. Other shipped and repo files (new rows, 2026-11-28)

| Entry | Asset path | What it is | Date | Source | Status | Approved by |
|---|---|---|---|---|---|---|
| APP-icons | `public/icons/*.png` (shipped) | TF blocks home-screen icon | 2026-10-13 (b5b235c) | Made in a Claude Code session; no outside tool recorded | Cleared. Whether drawn in code or with Astra, both tools' terms give the output to the user | Not recorded |
| DATA-words | `public/words.json` (shipped) | Picture and spelling word lists | 2026-10-14 (be7027f, af36871) | Written for the game | Cleared (own work) | Not recorded |
| DOC-posters | `docs/art/official-poster.png`, `official-poster-v1.png` | Cast reference posters | 2026-10-15 (ebc898c, 6f63530) | Astra | Cleared (OpenAI terms). The six real-toy characters on it follow CHR-original-8 | Not recorded |
| DOC-renders | `docs/v6/*.jpg`, `docs/SITREP_2026-10-14.pdf` | Before/after screenshots and a status report | 2026-10-14 to 10-19 | Game screenshots and own write-ups | Cleared (own work) | Not recorded |

### 3g. Recorded voice, sounds and music (added 2026-11-28, PR 27)

The synthesized sounds and music in 3e stay in the code as the fallback.

| Entry | Asset path | What it is | Date | Source | Status | Approved by |
|---|---|---|---|---|---|---|
| VOX-emma | `public/voice/emma/manifest.json`, `public/voice/emma/c/*.mp3` (1,119 clips: lines, pieces and numbers 0 to 100) | Emma, the narrator: every question, coaching line, cheer and battle call | 2026-11-28 | Kokoro-82M text-to-speech run offline by `tools/voice_build.py` from the game's own lines (`scripts/voice-lines.mjs`); model from npm `kokoro-q8-shards@1.0.0`, voice `bf_emma` from npm `kokoro-js@1.2.1`. No online service, no personal data | Cleared (open licence: Apache 2.0) | Voice picked by Matt, 2026-11-28, Novus Studios channel ("Emma"); clip set pending his listen |
| SFX-designed | `public/sfx/*.mp3` except `cheer` and `ooh` (28 files: three hit takes, impact, boom, landing, whooshes, power-up, star, coin, answer chimes, taps, countdown, perfect, charge, jump, fall, shield block, pop, turn chimes, thunder) | The game's sound effects, rebuilt 2026-11-28 after Matt asked for an upgrade | 2026-11-28 | Designed in layers by `tools/sfx_design.py`: synthesis (bells, mallets, sweeps, filtered noise, a synthetic room) plus three recorded CC0 layers from the Kenney packs (`hit`, `impact`, `land` from npm `@netforge/asset-library-files@0.2.0`, used inside the hits) | Cleared (own work on CC0 material; Kenney packs are CC0, the package NOTICE quotes each pack's License.txt) | Pending Matt's listen |
| SFX-crafted | `public/sfx/{cheer,ooh}.mp3` | A kids' crowd cheer with applause, a crowd "ooh" | 2026-11-28 | Made by `tools/sfx_craft.py` from filtered noise and Kokoro voices (see VOX-emma), pitched up and layered; level-matched by `tools/sfx_collect.py` | Cleared (own work; Kokoro is Apache 2.0) | Pending Matt's listen |
| SFX-uisfx (retired) | none (replaced by SFX-designed, 2026-11-28) | Menu and answer sounds used in the first version of PR 27 | 2026-11-28 | uisfx via npm `@wubbleai/community-sfx@0.1.0` | Retired: no longer shipped | n/a |
| MUS-sampled | `public/music/*.mp3` (15 tracks) | The game's own tunes from `src/audio/music.js`, unchanged, played on sampled instruments as seamless loops | 2026-11-28 | `tools/music_render.mjs`: spessasynth_core 4.4.5 (Apache 2.0) playing the GeneralUser GS 1.471 SoundFont (npm `generaluser@1.47.1`) | Cleared (own compositions, see MUS rows in 3e; SoundFont licence allows commercial music, see section 4) | Pending Matt's listen |

### 3h. Character move sounds (added 2026-11-29)

| Entry | Asset path | What it is | Date | Source | Status | Approved by |
|---|---|---|---|---|---|---|
| SFX-moves | `public/sfx/` (63 files): `arthur-finish`, `baa`, `baby-roar`, `barrel-clonk`, `bass-finish`, `bone-rattle`, `cannon-shot`, `cannon-shot-b`, `cannon-shot-c`, `crab-clack`, `crookhook-finish`, `fresh-batteries`, `giggle`, `glass-pop`, `glass-pop-b`, `glass-pop-c`, `gravity-vwoom`, `haunted-forest`, `hook-shing`, `howl`, `huff-puff`, `imp-jig`, `jackknife-finish`, `leaf-swirl`, `midnight-storm`, `nightwing-finish`, `nut-stash`, `orbital-strike`, `paw-stamp`, `paw-stamp-b`, `paw-stamp-c`, `paw-thud`, `payne-finish`, `plaque-swing`, `plasma-sweep`, `potion-storm`, `power-paws`, `pumpkin-thonk`, `pumpkin-thonk-b`, `pumpkin-thonk-c`, `rex-cannon`, `rex-finish`, `rex-roar`, `ribbit`, `rockfish-finish`, `roo-finish`, `servo-step`, `shield-zap`, `slide-whistle`, `sniff`, `snikt`, `splash`, `splash-small`, `splash-small-b`, `splash-small-c`, `squawk`, `stone-rumble`, `sword-draw`, `tidal-rage`, `toy-trumpet`, `tree-finish`, `witch-finish`, `wolfgang-finish` | Every toy's special move with its own finishing hit, the toys' other move sounds, the guard and dizzy sounds, and the minions' specials. Second pass (2026-11-29), after Matt asked for a big leap: each special is built as wind-up, impact and tail, each toy has its own key, instruments and room, and the busy hits have three takes. Which event plays which file: `src/audio/recorded.js` (`MOVE_SAMPLES`, `SPECIAL_FINISH`, `FIGHTER_SOUNDS`) | 2026-11-29 | Designed by `tools/sfx_moves.py` with the `tools/sfx_kit.py` building blocks (synthesis, filtered noise, resonators, a synthetic room) plus single notes of real orchestral instruments and drums rendered by `tools/sf2synth.py` from the GeneralUser GS 1.471 SoundFont (npm `generaluser@1.47.1`, the same bank as MUS-sampled). Only musical instrument and drum presets are used, none of the bank's sound-effect presets. Every melody and effect was written for TwinForge; Bassford's toy tune is his original eight-note melody, not any existing song. Commander Payne has no breathing and his halberd is a plasma crackle, not a beam-sword hum (docs/lore/commander-payne.md). Free CC0 libraries (Kenney, OpenGameArt, Sonniss, Freesound, Pixabay) could not be reached from the build machine on 2026-11-29, so none were used | Cleared (own work; GeneralUser GS licence allows commercial use, see section 4) | Pending Matt's listen |

## 4. Tool notes and sources

- **Astra / ChatGPT.** OpenAI Terms of Use (effective 2026-01-01, read 2026-11-28 at https://openai.com/policies/terms-of-use/): "you (a) retain your ownership rights in Input and (b) own the Output. We hereby assign to you all our right, title, and interest, if any, in and to Output." No general ban on commercial use. Limits that matter here: don't present output as human-made, and the assignment doesn't cover third-party material in the input (which is why CHR-original-8 stays open). Images made only by AI may get little or no copyright protection in the US, so others could copy them; that doesn't limit Matt's own use.
- **Hunyuan 3D.** Tencent Hunyuan 3D 2.0 Community License (released 2025-01-21, read 2026-11-28 at https://github.com/Tencent-Hunyuan/Hunyuan3D-2/blob/main/LICENSE): Tencent "claims no rights in Outputs You generate"; the licence "does not apply in the European Union, United Kingdom and South Korea", and outputs may not be used or distributed there; above 1 million monthly users a separate licence is needed. The hosted site (3d.hunyuanglobal.com, which now forwards to hy3d.tencent.ai) shows no readable terms without JavaScript.
- **Kokoro-82M** (VOX-emma, SFX-crafted). Apache 2.0 weights and voices, run on our own machine; nothing is sent anywhere.
- **Kenney sound packs** (SFX-designed) and **uisfx** (retired). CC0 1.0: no permission or credit needed, commercial use included. Credited anyway.
- **GeneralUser GS** (MUS-sampled, SFX-moves). Licence v2.0, read 2026-11-28 in the npm package: "You may use GeneralUser GS without restriction for your own music creation, private or commercial." Its author adds that he can't be 100% sure where every sample came from, though none came from commercial packs and he has never had a complaint since 2000. **spessasynth_core**, the player, is Apache 2.0.
- **Suno and Udio.** Not used. Suno's free tier is non-commercial (`docs/HANDOFF.md`). Nothing from either may be added until its row is cleared.
- **No paid licence was bought or needed** for anything in this review.

## 5. Open items (decisions for Matt)

1. **Real toys (CHR-original-8 and the matching models).** Which of Battle Rex, Young Arthur, Ragin' Rockfish, Spooky Tree, Remy Roo and Billy Bass are store-bought branded toys? Those need a redesign or new name before the game is shared outside the family. Family play is fine as is.
2. **Hunyuan models (3a).** Before public sharing, either read the Hunyuan site's terms while signed in and record them here, or replace the eight models. Also note: the game is on a public GitHub Pages site, which people in the EU and UK can open; the published licence excludes those places.
3. **Sign-off.** No approvals are recorded. Matt can approve the register as a whole (say so in the PR or the chat, and the date goes here).
4. **Old copies.** The child's name and age were removed from every current file on 2026-11-28 (`test/privacy.test.mjs` keeps them out of the game code). Earlier commits, the other open branches and the live site still have them until the next deploy; removing them from history means rewriting the repo's history or making it private.
