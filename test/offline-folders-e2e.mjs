// Offline copies stay per folder: opening a preview (/quick/, /port/ ...) must
// never replace or bloat the live game's offline copy.
// Usage: node build.mjs && node test/offline-folders-e2e.mjs
//
// Lays out a fake Pages site from dist/: the live game at /twinforge/, a preview
// with its own worker at /twinforge/quick/, and a preview with no worker at
// /twinforge/port/ (like the Godot port). The pages are tiny stand-ins so the
// test is about the real built sw.js, not the 3D game.
import chromium from '@sparticuz/chromium';
import puppeteer from 'puppeteer-core';
import http from 'node:http';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const dist = path.resolve('dist');
if (!fs.existsSync(path.join(dist, 'sw.js'))) throw new Error('run node build.mjs first');
const site = fs.mkdtempSync(path.join(os.tmpdir(), 'tf-offline-'));
const live = path.join(site, 'twinforge');
fs.cpSync(dist, live, { recursive: true });
fs.cpSync(dist, path.join(live, 'quick'), { recursive: true });
fs.mkdirSync(path.join(live, 'port'), { recursive: true });

const page = (title, sw) => `<!doctype html><html><head><title>${title}</title></head><body><h1>${title}</h1>
<img src="./icons/icon-192.png"><script>
${sw ? "navigator.serviceWorker.register('./sw.js');" : ''}
fetch('./words.json').catch(() => {});
${title === 'PORT' ? "fetch('./index.pck').catch(() => {});" : ''}
</script></body></html>`;
fs.writeFileSync(path.join(live, 'index.html'), page('LIVE', true));
fs.writeFileSync(path.join(live, 'quick', 'index.html'), page('QUICK', true));
fs.writeFileSync(path.join(live, 'port', 'index.html'), page('PORT', false));
fs.writeFileSync(path.join(live, 'port', 'index.pck'), Buffer.alloc(256 * 1024));
fs.cpSync(path.join(dist, 'icons'), path.join(live, 'port', 'icons'), { recursive: true });
fs.copyFileSync(path.join(dist, 'words.json'), path.join(live, 'port', 'words.json'));

const types = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png', '.webmanifest': 'application/manifest+json', '.json': 'application/json' };
const server = http.createServer((req, res) => {
  let p = decodeURIComponent(req.url.split('?')[0]);
  if (p.endsWith('/')) p += 'index.html';
  const f = path.join(site, p);
  if (!f.startsWith(site) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream', 'cache-control': 'no-store' });
  fs.createReadStream(f).pipe(res);
}).listen(0);
const BASE = `http://localhost:${server.address().port}/twinforge/`;

let failed = 0;
const check = (name, ok, extra = '') => { if (!ok) failed++; console.log(`${ok ? 'PASS' : 'FAIL'} ${name} ${extra}`); };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const browser = await puppeteer.launch({ executablePath: await chromium.executablePath(), args: [...chromium.args.filter((a) => a !== '--single-process'), '--disable-dev-shm-usage'], headless: true });
const tab = await browser.newPage();

// open a folder's page, wait for its worker (if any) to take control, reload once so it serves
const visit = async (url, sw) => {
  await tab.goto(url, { waitUntil: 'load' });
  if (sw) {
    await tab.evaluate(() => navigator.serviceWorker.ready);
    await tab.reload({ waitUntil: 'load' });
    await tab.waitForFunction(() => !!navigator.serviceWorker.controller, { timeout: 10000 });
  }
  await sleep(500); // let the workers' cache.put calls land
};

const cacheReport = () =>
  tab.evaluate(async () => {
    const out = {};
    for (const k of await caches.keys()) {
      const c = await caches.open(k);
      const reqs = await c.keys();
      const folder = k.startsWith('tf:') ? k.split(':')[1] : '/twinforge/';
      const page = await c.match(location.origin + folder + 'index.html');
      out[k] = { urls: reqs.map((r) => new URL(r.url).pathname), page: page ? (await page.text()).match(/<title>(\w+)/)?.[1] : null };
    }
    return out;
  });

await visit(BASE, true);
await visit(BASE + 'quick/', true);
await visit(BASE + 'port/', false);
await visit(BASE + 'quick/?again', false);

await tab.goto(BASE, { waitUntil: 'load' });
const report = await cacheReport();
const keys = Object.keys(report);
const rootKey = keys.find((k) => k.startsWith('tf:/twinforge/:'));
const quickKey = keys.find((k) => k.startsWith('tf:/twinforge/quick/:'));
check('live game has its own cache', !!rootKey, keys.join(', '));
check('quick preview has its own cache', !!quickKey);
check("live game's saved page is still the live game", report[rootKey]?.page === 'LIVE', `got ${report[rootKey]?.page}`);
const strays = (report[rootKey]?.urls || []).filter((u) => u.startsWith('/twinforge/quick/') || u.startsWith('/twinforge/port/'));
check("no preview files in the live game's cache", strays.length === 0, strays.slice(0, 4).join(' '));
check('the worker-less port preview cached nothing anywhere', !keys.some((k) => report[k].urls.some((u) => u.startsWith('/twinforge/port/'))));
check("quick's cache holds only quick's files", (report[quickKey]?.urls || []).every((u) => u.startsWith('/twinforge/quick/')));

// offline: each folder still opens its own page
await tab.setOfflineMode(true);
await tab.goto(BASE, { waitUntil: 'load' }).catch(() => {});
check('offline, the live game opens the live game', (await tab.title().catch(() => '')) === 'LIVE', await tab.title().catch(() => '?'));
await tab.goto(BASE + 'quick/', { waitUntil: 'load' }).catch(() => {});
check('offline, the quick preview opens itself', (await tab.title().catch(() => '')) === 'QUICK', await tab.title().catch(() => '?'));
await tab.setOfflineMode(false);

// a new quick build must clean only quick's old cache, never the live game's
await tab.goto(BASE + 'quick/', { waitUntil: 'load' });
const sw = path.join(live, 'quick', 'sw.js');
fs.writeFileSync(sw, fs.readFileSync(sw, 'utf8').replace(/tbb-\d{12}/, 'tbb-999999999999'));
await tab.evaluate(async () => { const r = await navigator.serviceWorker.getRegistration(); await r.update(); });
await sleep(2500);
const after = Object.keys(await cacheReport());
check('updating a preview keeps the live cache', after.includes(rootKey), after.join(', '));
check("updating a preview drops only that preview's old cache", !after.includes(quickKey) && after.some((k) => k.startsWith('tf:/twinforge/quick/:') && k.endsWith('999999999999')), after.join(', '));

// a cache left by the old worker (named just tbb-<build>) goes only when the live game's worker updates
await tab.goto(BASE, { waitUntil: 'load' });
await tab.evaluate(async (base) => { const c = await caches.open('tbb-111111111111'); await c.put(base + 'index.html', new Response('<title>OLD</title>')); }, BASE);
await tab.goto(BASE + 'quick/', { waitUntil: 'load' });
fs.writeFileSync(sw, fs.readFileSync(sw, 'utf8').replace(/tbb-\d{12}/, 'tbb-999999999998'));
await tab.evaluate(async () => { const r = await navigator.serviceWorker.getRegistration(); await r.update(); });
await sleep(2500);
check("a preview's update leaves the old worker's live cache alone", (await tab.evaluate(() => caches.keys())).includes('tbb-111111111111'));
await tab.goto(BASE, { waitUntil: 'load' });
const rsw = path.join(live, 'sw.js');
fs.writeFileSync(rsw, fs.readFileSync(rsw, 'utf8').replace(/tbb-\d{12}/, 'tbb-999999999997'));
await tab.evaluate(async () => { const r = await navigator.serviceWorker.getRegistration(); await r.update(); });
await sleep(2500);
const fin = await tab.evaluate(() => caches.keys());
check("the live game's update removes the old worker's cache", !fin.includes('tbb-111111111111'), fin.join(', '));
check("the live game's update keeps quick's cache", fin.some((k) => k.startsWith('tf:/twinforge/quick/:')));

await browser.close();
server.close();
fs.rmSync(site, { recursive: true, force: true });
console.log(failed ? `${failed} FAILED` : 'all passed');
process.exit(failed ? 1 : 0);
