# 005: Plaque Attack replaces the head-turn

Date: 2026-11-28. Status: accepted (Matt's go to add it, Nov 28).

## Context

The talking wall fish was built around a real product's signature traits: its
name, the song it sings, and the head that turns out toward you when it sings.
PR 20 renamed him William Bassford and gave his moves original names. The
head-turn was still in the code-built rig (`render3d/family-rigs.js`), and the
Nov 25 review recommended a signature of his own: "he unhooks from the plaque
and swings it like a shield."

## Decision

- The code-built rig no longer turns his head toward the player when he
  sings. He lifts his chin instead. (The imported model never had the turn.)
- His guard, Wall Mount, now shows Plaque Attack: a 3D walnut plaque with a
  raised oak panel, brass screws, an engraved BASSFORD nameplate and a hanger
  on the back. Shield up: he unhooks it from behind him and swings it round in
  front (gold swing streak, wooden knock, a sheen across the wood). A blocked
  hit: the plaque jolts back and wood chips fly. Shield down: it swings back.
  The panel keeps the darker outline of where he hung for years.
- It is driven by the fighter's existing shield value
  (`def.shieldStyle = 'plaque'`, `render3d/plaque.js`), so battle rules and
  the choreography are unchanged. The move's name and what it does in a fight
  stay as PR 20 left them.

## Consequences

- Only William Bassford uses it. Other toys keep the energy shield.
- The 2D fallback stage (no WebGL) still draws the energy shield for him.
- About 15 small meshes while the plaque is out and none when it isn't;
  textures are painted once per battle.
