import chromium from '@sparticuz/chromium';
import puppeteer from 'puppeteer-core';
import fs from 'node:fs';
const out = process.argv[2], ink = process.argv[3] || '0.5';
const ids = (process.argv[4] || 'crookhook,jackknife,wolfgang,payne').split(',');
const b = await puppeteer.launch({ executablePath: await chromium.executablePath(), args: [...chromium.args.filter(a => a !== '--single-process'), '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'], headless: true, protocolTimeout: 300000 });
const pg = await b.newPage();
pg.on('console', (m) => { if (m.type() === 'error' || m.type() === 'warn') console.log('[page]', m.text().slice(0, 200)); });
pg.on('pageerror', (e) => console.log('[pageerror]', e.message));
await pg.goto(`http://127.0.0.1:8765/scratch/procx/export.html?ink=${ink}`);
await pg.waitForFunction(() => window.ready === true, { timeout: 30000 });
for (const id of ids) {
  const r = await pg.evaluate((i) => window.exportRig(i), id);
  fs.mkdirSync(`${out}/${id}`, { recursive: true });
  fs.writeFileSync(`${out}/${id}.glb`, Buffer.from(r.glb, 'base64'));
  for (const [k, v] of Object.entries(r.faces)) fs.writeFileSync(`${out}/${id}/${k}.png`, Buffer.from(v.split(',')[1], 'base64'));
  delete r.glb; delete r.faces;
  console.log(JSON.stringify(r));
}
await b.close();
