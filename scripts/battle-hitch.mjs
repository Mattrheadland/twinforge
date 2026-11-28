// Plays one fight by itself (learning off) and lists every frame where three.js builds a new shader
// program or uploads a texture after the intro. Those are the first-time freezes behind a long "worst"
// frame on a phone. Usage: node build.mjs && HERO=nightwing FOE=roo node scripts/battle-hitch.mjs
// Software GL here, so ignore its timings; the program and texture counts are what matter.
import chromium from '@sparticuz/chromium';
import puppeteer from 'puppeteer-core';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
const root = path.resolve(process.argv[2] || 'dist');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png', '.jpg': 'image/jpeg', '.glb': 'model/gltf-binary', '.json': 'application/json', '.webp': 'image/webp' };
const server = http.createServer((req, res) => {
  let p = decodeURIComponent(req.url.split('?')[0]); if (p.endsWith('/')) p += 'index.html';
  const f = path.join(root, p); if (!f.startsWith(root) || !fs.existsSync(f)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(res);
}).listen(0);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const browser = await puppeteer.launch({ executablePath: await chromium.executablePath(), args: chromium.args.filter((a) => a !== '--single-process'), headless: true, protocolTimeout: 600000 });
const page = await browser.newPage();
const errs = []; page.on('pageerror', (e) => errs.push(String(e)));
await page.setViewport({ width: 480, height: 220, deviceScaleFactor: 1, isMobile: true, hasTouch: true, isLandscape: true });
await page.evaluateOnNewDocument(() => {
  window.__TBB_TEST__ = true;
  window.__log = []; window.__frames = 0;
  const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (cb) => raf((ts) => {
    const app = window.__tbb && window.__tbb.app, r = app && app.stage && app.stage.renderer;
    const p0 = r ? (r.info.programs || []).length : 0, t0 = r ? r.info.memory.textures : 0, g0 = r ? r.info.memory.geometries : 0;
    const s = performance.now(); cb(ts); const ms = performance.now() - s; window.__frames++;
    if (!r) return;
    const dp = (r.info.programs || []).length - p0, dt = r.info.memory.textures - t0, dg = r.info.memory.geometries - g0;
    if (dp || dt || ms > 40) window.__log.push({ at: Math.round(s), ms: Math.round(ms), dp, dt, dg, phase: app.battle && app.battle.phase, names: dp > 0 ? r.info.programs.slice(-dp).map((p) => p.cacheKey) : undefined, who: dp > 0 ? (() => { const np = r.info.programs.slice(-dp); const hits = []; app.stage.scene.traverse((o) => { const ms = Array.isArray(o.material) ? o.material : o.material ? [o.material] : []; for (const m of ms) { const pr = r.properties.get(m).currentProgram; if (np.includes(pr)) { let path = []; for (let q = o; q && path.length < 5; q = q.parent) path.push(q.name || q.type); hits.push({ path: path.join('<'), mat: m.type, side: m.side, transparent: m.transparent, vc: m.vertexColors, blend: m.blending, map: !!m.map, visible: o.visible, geo: o.geometry && o.geometry.type, verts: o.geometry?.attributes?.position?.count }); } } }); return hits.slice(0, 6); })() : undefined });
  });
});
await page.goto(`http://localhost:${server.address().port}/`, { waitUntil: 'load' });
await sleep(4000);
const HERO = process.env.HERO || 'nightwing', FOE = process.env.FOE || 'roo';
await page.evaluate((h, f) => {
  const app = window.__tbb.app;
  app.save.data.settings.learning = false;
  const rr = app.stage.renderer, orig = rr.render.bind(rr);
  window.__renders = [];
  rr.render = (scene, cam) => { const p0 = rr.info.programs.length; orig(scene, cam); const dp = rr.info.programs.length - p0; if (dp) { const np = rr.info.programs.slice(-dp); const hits = []; scene.traverse((o) => { const ms = Array.isArray(o.material) ? o.material : o.material ? [o.material] : []; for (const m of ms) if (np.includes(rr.properties.get(m).currentProgram)) { let path = []; for (let q = o; q && path.length < 6; q = q.parent) path.push((q.name || q.type) + (q.visible ? '' : '(hidden)')); hits.push({ path: path.join(' < '), side: m.side, transparent: m.transparent, color: m.color && m.color.getHexString(), geo: o.geometry && o.geometry.type, verts: o.geometry?.attributes?.position?.count, ud: Object.keys(o.userData || {}) }); } }); window.__renders.push({ at: Math.round(performance.now() - window.__mark), main: scene === app.stage.scene, rt: !!rr.getRenderTarget(), hits: hits.slice(0, 8), stack: new Error().stack.split('\n').slice(2, 9).join(' | ') }); } };
  window.__mark = Math.round(performance.now());
  app.startBattle(h, f);
  const kinds = ['quick', 'power', 'special', 'guard'];
  let k = 0;
  window.__driver = setInterval(() => {
    const b = app.battle; if (!b) return;
    const tgt = document.querySelector('.si-target');
    if (tgt) { tgt.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true, button: 0 })); return; }
    if (b.phase === 'choose') b.onAction(kinds[k++ % kinds.length]);
  }, 900);
}, HERO, FOE);
for (let i = 0; i < 60; i++) {
  await sleep(5000);
  const s = await page.evaluate(() => ({ ph: window.__tbb.app.battle?.phase, n: window.__log.length, f: window.__frames, ended: !!document.querySelector('.result, .victory, .end-screen') }));
  console.error('t', i * 5, JSON.stringify(s));
  if (!s.ph || s.ph === 'end' || s.ph === 'gone') break;
}
await sleep(4000);
const out = await page.evaluate(() => ({ renders: window.__renders, log: window.__log, mark: window.__mark, frames: window.__frames, progs: window.__tbb.app.stage.renderer.info.programs.length }));
console.log('frames', out.frames, 'programs at end', out.progs);
for (const e of out.log) if (e.at >= out.mark) console.log(JSON.stringify({ ...e, at: e.at - out.mark }));
console.log(JSON.stringify(out.renders, null, 1));
console.log('errors', errs.length ? errs.slice(0, 5) : 'none');
await browser.close(); server.close();
