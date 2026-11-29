# Baking the code-built toys for Godot

Capt'n Crookhook, Jack-Knife, Big Bad Wolfgang and Galactic Hunter are built in code in the
live game (src/render3d/villain-rigs.js). These files run that same code in headless Chromium
and save each toy as models/proc/<id>.glb plus its face in five expressions
(models/proc/<id>/face<n>_<state>.png). scenes/battle/proc_fighter.gd poses them.

1. Copy src/render3d/{roster-rigs,toon,rig-polish,villain-rigs}.js to scratch/procx/render3d/,
   and these files to scratch/procx/.
2. `python3 scratch/procx/patch.py` names every part each rig.apply() moves.
3. From the repo root: `python3 -m http.server 8765 --bind 127.0.0.1`
4. `node run.mjs <out dir> 0.5` (needs puppeteer-core and @sparticuz/chromium). 0.5 is the
   outline thickness against the live game's, to match the Godot toys' thinner ink.
5. Copy the out dir's contents to godot/models/proc/.
