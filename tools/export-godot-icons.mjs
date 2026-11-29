// Writes the game's chunky outlined SVG icons as files Godot imports (godot/ui/icons/*.svg).
//   - every ICON entry from src/ui/icons.js        -> <name>.svg
//   - the question screen's counting items          -> item_<kind>[_<n>].svg   (src/ui/challenge.js ITEM_SVG x ITEM_COLORS)
//   - the question screen's shapes, filled white    -> shape_<shape>.svg       (tinted in Godot: white x colour = colour, ink stays ink)
// The challenge art is read straight out of challenge.js (no copy to drift). Each SVG gets a
// width/height of 2x its viewBox so Godot's default import (scale 1) stays crisp at gem size.
// Run: node tools/export-godot-icons.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { ICON } from '../src/ui/icons.js';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const out = path.join(root, 'godot/ui/icons');
fs.mkdirSync(out, { recursive: true });

const SIZE = 2; // rasterise at 2x the viewBox
function sized(svg) {
  const vb = /viewBox="([\d.\s-]+)"/.exec(svg);
  const [, , w, h] = vb ? vb[1].trim().split(/\s+/).map(Number) : [0, 0, 100, 100];
  let s = svg.replace(/\s+/g, ' ').trim();
  if (!/xmlns=/.test(s)) s = s.replace('<svg ', '<svg xmlns="http://www.w3.org/2000/svg" ');
  s = s.replace('<svg ', `<svg width="${w * SIZE}" height="${h * SIZE}" `);
  // ThorVG wants plain colours: rgba(r,g,b,a) -> fill + fill-opacity
  s = s.replace(/fill="rgba\((\d+),\s*(\d+),\s*(\d+),\s*([\d.]+)\)"/g, (_m, r, g, b, a) =>
    `fill="#${[r, g, b].map((x) => Number(x).toString(16).padStart(2, '0')).join('')}" fill-opacity="${a}"`);
  return s + '\n';
}

// pull the challenge art out of challenge.js
const src = fs.readFileSync(path.join(root, 'src/ui/challenge.js'), 'utf8');
const a = src.indexOf('const INK');
const b = src.indexOf('const MATH_KINDS');
const art = new Function(`${src.slice(a, b).replace(/^export /gm, '')}; return { ITEM_SVG, ITEM_COLORS, SHAPE_PATH, shapeSvg };`)();

const files = {};
for (const [name, svg] of Object.entries(ICON)) files[`${name}.svg`] = sized(svg);
for (const [kind, fn] of Object.entries(art.ITEM_SVG)) {
  if (fn.length === 0) files[`item_${kind}.svg`] = sized(fn());
  else art.ITEM_COLORS.forEach((c, i) => { files[`item_${kind}_${i}.svg`] = sized(fn(c)); });
}
for (const shape of Object.keys(art.SHAPE_PATH)) files[`shape_${shape}.svg`] = sized(art.shapeSvg(shape, '#ffffff'));

for (const [f, s] of Object.entries(files)) fs.writeFileSync(path.join(out, f), s);
console.log(`wrote ${Object.keys(files).length} icons to godot/ui/icons`);
