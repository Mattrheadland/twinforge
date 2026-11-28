# Performance budget

Matt's rule (Nov 26 2026): "I need a smooth game, no lagging" and "don't sacrifice graphics." Both hold.
This page says what "smooth" means in numbers, how to measure it on a real device, and what a graphics
change has to show before it merges.

## The numbers

Measured with the speed readout during a real fight (the 3D battle, both toys on screen), over its
last 10 seconds.

| Device | Target (SMOOTH) | Floor (never worse) |
|---|---|---|
| iPhone (Luca's device first, then Matt's iPhone 15 Pro) | 58 to 60 fps, worst frame 50 ms or less, slow frames 1% or less | 30 fps average, worst frame 100 ms or less, slow frames 5% or less |
| iPad | same as iPhone | same as iPhone |
| Laptop or desktop browser | same as iPhone | same as iPhone |

- **fps:** average frames per second. 60 is the screen's own limit on most iPhones and iPads.
- **worst:** the longest single frame. One frame over about 100 ms is a hitch a kid can see.
- **slow:** the share of frames slower than 30 fps (over 33 ms).
- The readout colours its first line: green SMOOTH meets the target, yellow OK is between target and floor,
  red SLOW is under the floor.
- An even 30 fps with no hitches usually means the phone is in Low Power Mode, which caps the screen at
  30. Turn Low Power Mode off before measuring.

Triangles and draw calls are shown too. They have no fixed cap yet: the first readings from Luca's device
set the baseline, and from then on a graphics PR says how much it adds. If a change pushes a fight out of
SMOOTH on Luca's device, it gets reworked (better meshes, fewer draws, baked detail) before it merges. It
does not get merged with the picture turned down.

## How to measure

1. Open the game with `?fps` at the end of the address (for example the preview link plus `?fps`), or turn on
   **Settings > Speed readout**.
2. Start a fight and play it normally for at least 15 seconds.
3. Take a screenshot while the readout shows. It has the speed, the triangles, the picture size, the build and
   the device on it, which is everything needed.

## The safety net

`src/render3d/quality-governor.js` watches frame times. If a phone is slow for a few seconds in a row it
lowers the 3D render resolution one step (the readout then says "stepped down"). A phone that holds 60 fps
never trips it. Since Nov 28 it works in the sharp look too (half a step at a time), not only in retro mode.
A reading taken after a step-down is a fail for the budget, even if the fps number looks fine.

## First-time freezes (worst frame)

A smooth average with one long "worst" frame is nearly always the phone building a shader the first
time something appears. Matt's first iPhone reading (Nov 28 2026, build 202611282021) was 58 fps with
one 136 ms frame. A scripted fight traced it to the power-up aura: it is hidden until a toy charges, so
three.js built its shader at that moment, mid-fight.

The fix keeps every effect exactly as it looks: `Stage3D.warmShaders()` runs when the fighters are
placed, switches hidden effects on for one tiny off-screen draw, and builds all their shaders during the
intro. A new effect that starts hidden (a prop, a glow, a special-move mesh) must be in the scene by
then, or be added to the warm-up list. Check with `node scripts/battle-hitch.mjs` (it plays one fight by itself): no new
shader programs should appear after the intro.

## Every graphics PR

Attach a speed readout screenshot from Luca's device, taken in a fight, before and after the change.
