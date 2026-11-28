# TwinForge art bible (locked direction, Nov 28 2026)

This is the one look for the near-final game, proved first in the /fight/ preview (Battle Rex vs
Spooky Tree in the Moonlit Grove). Where it disagrees with docs/STYLE_GUIDE.md (v5.1), this wins.
The style guide's toy rules (scale, faces, ink, imported models) still hold.

## In one line
**Carved toys, halfway to a big modern game.** Toys and sets look sculpted, like carvings with
crisp faceted planes, painted in bold saturated colour. The presentation is flashy and modern
(glow, bloom-like halos, big readable type, smooth motion) without copying any existing game.

Matt's words: "almost looks like a carving or sculpture", married "somewhere in the middle" with a
Fortnite-like vibe, "don't go full blown Fortnite", "flashy so that the kids like it", not "just another
app", effects that match what they are and not "a cheap little Pokemon flash", "more detail is better".

**Confirmed by Matt after playing the preview (Nov 28):** "Love the attack icons/buttons though and the new
glassy format look. That's definitely the right direction." The round carved stone buttons with big
icons, the glassy crystal gems and the glassy panels are locked. New screens and features build on
them; don't swap them for another style.

## What changes from v5.1
| | v5.1 (live game) | Locked direction |
|---|---|---|
| Resolution | 400-pixel retro crunch | Full sharp resolution, no pixelation |
| HUD | Pixel font, segmented bars, CRT scanlines | Rounded heavy type, carved panels, smooth gradient bars, no scanlines |
| Buttons | Cabinet buttons in a row | Big round carved stones, thumbs left and right, icon first, one short word |
| Arenas | 2.5D room with a back wall | Fully 3D place with depth layers: sky, far ridges, mid trees, clearing, front framing |
| Effects | 2D bursts and POW words over the scene | 3D crystal shards, bolts, rings, cages that live in the scene; short words only for big moments |
| Questions | Card that covers the fight | Slim banner at the top, answers as gems over the arena floor |

## Shapes
- **Faceted, never blocky.** Sculpt with planes, like chisel cuts. Flat shading per facet is the look.
  Toys: style guide rules. Sets: 6 to 12 sided shapes, bevel the silhouettes, no plain boxes.
- **Clear silhouettes.** Big shape first, then medium, then small detail. Kids read the outline first.
- **Crystal is the signature material.** Every arena has at least one crystal or glowing focal shape;
  hits and answers are crystal too, so the question, the attack and the world look like one thing.

## Light and colour
- **Toys pop, the set sits back.** Only toys get the rim light (toon.js `uRimK`); set pieces have it
  set to 0. Sets are mid-value and slightly cool; toys keep their bold paint.
- **Night arenas first.** Dark blue-violet sky gradient, one big moon or light source, glowing focal
  points. Day arenas follow the same layering with a warm sky.
- **Crystal palette** (gems, bolts, shards): cyan #5FE3FF, pink #FF6FD8, violet #B58CFF, gold #FFC94A.
  Shatter is pale ice #9FE8FF. Combo is gold to orange.
- **Ink** #14111A around toys, props, buttons, gems and lettering. Floors and skies have none.

## Effects rule
An effect looks like the thing that made it. A crystal answer is a crystal bolt that charges the toy;
a hit throws shards in the move's colour; a brace is a cage you can see; a shatter breaks it into
pieces that fall with weight. No generic flashes, no screen-filling white. Bigger answer, bigger
effect (combo x2 and x3 add rings and more shards).

**Named attacks.** Every attack says its name on screen as it is thrown, in the round carved type, in
the attack's colour. Each toy has three named standard attacks (data/strike-moves.js), and each one
lands with its own crystal signature (render3d/strike-fx.js): bite (jaws of light snap shut), slash
(crossing arcs), quake (a ring races along the floor, crystals punch up), spikes (crystals erupt
under the foe), nova (the finisher's bloom), rain (crystals fall from the sky), spiral (shards whirl
in, then fling out). Projectiles are 3D crystals, not flat bolts. A toy's third attack is its finisher
and should look the biggest.

## Type and UI
- Rounded heavy sans (`--font`), white with a thick ink outline and a drop shadow, for names, pops and
  buttons. No pixel or bitmap fonts in the fight.
- Panels and buttons look carved: dark ink rim, a light inner edge, a soft cast shadow.
- Thumb zones: defend on the left (Guard, Jab), attack on the right (Attack, Special). The youngest
  band gets the biggest stones (Attack about 150 UI px, about 2 cm on a phone).

## Speed budget (it has to stay smooth)
- Arena: about 60 draw calls after batching (render3d/static-batch.js), under 60k triangles.
- Effects pool shards in one instanced mesh (160 max), no new materials per hit.
- One shadow-free light setup; glows are unlit materials plus additive halos, not post-processing.
