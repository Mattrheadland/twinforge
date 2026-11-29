Sculpted minion models (final character audit, Nov 29 2026). One rigid-skinned GLB per minion,
`<id>.rigged.glb`, with one bone per moving part named as the parts in board/minions.gd, plus
`<id>_albedo.png`, `<id>_normal.png`, `<id>_emit.png`. Made with the fighters' sculpt kit at twice
minion size, front +X. Minions.build() swaps each part's code-built mesh for its sculpted piece.
