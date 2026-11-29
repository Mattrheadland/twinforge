# TwinForge in Godot: port plan

Started Nov 28 2026. Matt: "GODOT IS THE WAY"; web version first, as visually high quality as possible; PC build later; App Store later. Smooth with no lag on his iPhone 16 Pro (Luca plays on it too) AND no cuts to graphics.

Branch `godot-port` (off `godot-sample`, with `main` merged in). Project: `godot/`. The three.js game in `src/` stays live and untouched until Matt says otherwise. Preview deploys go to their own folder on gh-pages (`/port/`), keeping `/quick/`, `/fight/`, `/audio/`, `/godot/`.

## What the port is
The battle that ships is the answer-is-the-attack fight (PR #28, `/fight/`): carved round "glassy" buttons Matt locked in, three named attacks per toy, answers as crystal gems in the arena, combo, brace and Break it. The classic 2x2 menu and full-screen quiz card are not ported.

## Layout
| Path | What |
|---|---|
| `autoload/data.gd` | Tables from `src/data` (JSON made by `tools/export-godot-data.mjs`; never edit the JSON by hand) |
| `autoload/save.gd` | Local save, same shape as `src/save.js` |
| `autoload/sound.gd` | Effects, music, Emma's recorded voice |
| `autoload/game.gd` | Scene switching, battle start/finish, settings shortcuts |
| `core/` | Pure rules ported 1:1 from `src/logic` (battle, questions, difficulty, Elo, progression...). Checked against the JS by fixtures in `tests/` |
| `scenes/boot` | Loading cover + one-time warm-up of every effect and shader (no first-use freezes) |
| `scenes/title`, `toy_pick`, `vs`, `result`, `settings` | Menus |
| `scenes/battle` | The fight: arena, toys, effects, camera, strike HUD, question gems |
| `scenes/board`, `scenes/progression` | Board and progression (built by the board thread, plugs in through `Game`) |
| `ui/glass.gd` | The carved glass button and shared HUD look |

## Contract for other threads
- Start a fight: `Game.start_battle({"hero": id, "foe": id, "arena": id, "from": "board", "boss": false})`.
- Get the result: connect `Game.battle_finished(result: Dictionary)`; result has `result` ("win"/"lose"), `hero`, `foe`, `stars`, `xp`, `turns`, `from`.
- Switch screens: `Game.goto("board")` loads `res://scenes/board/board.gd` (a script extending Node; `Game` instantiates it).
- Save data lives in `Save.data` (same keys as the JS save: `progress`, `toys`, `player`, `campaign`...). Call `Save.write()` after changes.

## Smoothness rules (from the iPhone tests on the sample fight)
- Every effect, shader and particle program is warmed once behind the loading cover before any fight (`scenes/boot`), so nothing compiles mid-fight.
- Static scenery is merged into a few meshes on web; no full-screen copies (no SSR, SSAO, glow read-backs) on the web renderer.
- 3D renders at about 1800 px across at most; HUD stays full sharpness.
- `?fps` shows the speed readout; every frame over 40 ms is logged with the moment it happened.

## Phases
1. **P1 playable preview**: boot + warm-up, title, grown-up gate (age band, learning on/off, timing taps, read aloud, volumes, reduced motion, speed readout), toy pick (the 8 toys with models), VS, the full strike fight with questions and learning-off input, win/nap with stars and XP, first-session guided fight, music, effects and Emma's voice.
2. **P2**: board and progression (board thread), tournament and arcade, players (3 profiles), more arenas in 3D, code-built toys (Crookhook, Jack-Knife, Wolfgang, Galactic Hunter) and minions, gear-up, toy box, learning report, backup export/import.
3. **P3**: PC build (Forward+), then iPhone app (needs a Mac or cloud Mac; Matt's call).

## Not changed
Character looks (redesign paused by Matt), rules and numbers (ported exactly), question content.
