# TwinForge Godot sample fight

A side-by-side comparison piece, not part of the game. TwinForge stays on three.js.
This is one fixed, choreographed fight (Battle Rex vs Spooky Tree in the Haunted
Forest, about 27 seconds) built in Godot 4.7 so the same moments can be compared
with the three.js game.

Nothing here ships with the game: it lives on the `godot-sample` branch only.

## Open it on a PC (Godot 4.7.2)
1. Open Godot 4.7.2.
2. Click **Import**, pick `godot-sample/project.godot` in this repo, click **Import & Edit**.
3. Wait for the first import to finish (about a minute).
4. Press **F5** (or the Play button, top right).

The fight plays once and closes. Press F5 again to replay.

## What it shows off
- Fully 3D Haunted Forest built in code: rolling ground, twisted trees, glowing mushrooms, lanterns with real light and shadows, fireflies, ground mist, moon and stars.
- Lighting: moonlight with soft shadows, warm lantern lights, cool rim light, volumetric fog (light shafts), SSAO and screen-space indirect light, bloom, AgX tone mapping, depth of field.
- Toys: the same Rex and Tree models as the game, rigged with the same joints but soft seams, painted with a toy shader (metal plating on Rex, glowing ember cracks on the Tree, rim light, hit flash, thin ink line).
- Effects: GPU particles with trails and bounces, energy orb and beam, heat-shimmer shockwave, scorch decal, crystal answer gems with refraction, haunted roots growing out of the ground, ghost wisps, falling leaves, confetti, 3D impact words, hit-stop and slow motion.

## Renderer tiers
Godot picks a renderer per platform. The same project runs in all three:
- **Forward+**: PC and Mac. Everything above.
- **Mobile**: a native iPhone or Android app. No volumetric fog, SSAO or SSIL.
- **Compatibility**: web builds (browser, like TwinForge today). WebGL 2 only, so the fewest effects.

To try another tier from a terminal: `godot --path godot-sample --rendering-method mobile`
(or `gl_compatibility`).

## Files
- `scripts/main.gd`: the fight director (timeline, camera, HUD).
- `scripts/arena.gd`: the Haunted Forest.
- `scripts/fighter.gd`: loads a toy, paints it, poses its bones.
- `scripts/fx.gd`: all effects.
- `shaders/`: toy paint, ink line, carved props, ground, sky, beam, shield, shockwave, roots.
- `models/`: Rex and Tree, rigged from `assets/models/` by `tools/rig_export.py`.
- `tex/`: the models' own textures plus a glow mask and a detail normal map made from them.

Rights: the toy meshes are the same Hunyuan 3D outputs the game already uses (see the
game's rights notes). Everything else here is made in code; no outside art or sound.
