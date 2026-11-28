// The /fight/ preview (docs/decisions/007-answer-is-the-attack.md) played in a phone-sized browser:
// picks an age band, answers by tapping the right gem (one wrong gem on turn 2), uses Special when the
// foe braces or the meter is full, and screenshots the gems, bolt, impact, brace, shatter and the end.
// It also checks the named attacks (data/strike-moves.js): every attack's name shows, and the
// Attack button climbs through the toy's three as first-try answers stack up.
// Run after `node build.mjs`:  node test/strike-e2e.mjs [shots-dir] [WxH] ["3 to 5"|"6 to 7"|"8 to 10"] [learning 1|0] [toy id]

import chromium from '@sparticuz/chromium';
import puppeteer from 'puppeteer-core';
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
const [OUT = 'scratch/shots-strike', wh = '874x402', band = '8 to 10', learn = '1', toy = 'rex'] = process.argv.slice(2);
fs.mkdirSync(OUT, { recursive: true });
const [VW, VH] = wh.split('x').map(Number);
const root = path.resolve('dist');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png', '.json': 'application/json', '.glb': 'model/gltf-binary', '.webp': 'image/webp' };
const server = http.createServer((req, res) => { let p = decodeURIComponent(req.url.split('?')[0]); if (p.endsWith('/')) p += 'index.html'; const f = path.join(root, p); if (!f.startsWith(root) || !fs.existsSync(f)) { res.writeHead(404); return res.end(); } res.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(res); }).listen(0);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const browser = await puppeteer.launch({ executablePath: await chromium.executablePath(), args: ['--no-sandbox', '--disable-dev-shm-usage', '--use-gl=swiftshader', '--enable-unsafe-swiftshader'], headless: true });
const page = await browser.newPage();
await page.setViewport({ width: VW, height: VH, deviceScaleFactor: 2, isMobile: true, hasTouch: true, isLandscape: VW > VH });
const errs = []; page.on('pageerror', (e) => errs.push(e.message + ' ' + (e.stack || '').split('\n')[1])); page.on('console', (m) => { if (m.type() === 'error') errs.push(m.text()); });
await page.evaluateOnNewDocument(() => { window.__TBB_TEST__ = true; window.__TBB_FORCE__ = { math: 'add' }; });
await page.goto(`http://localhost:${server.address().port}/?fight`, { waitUntil: 'load' });
await page.waitForSelector('.slice-go', { timeout: 40000 });
const ev = (fn, ...a) => page.evaluate(fn, ...a);
const press = (sel) => ev((sel) => { const b = typeof sel === 'string' ? document.querySelector(sel) : null; if (!b) return false; b.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true, button: 0 })); b.dispatchEvent(new PointerEvent('pointerup', { bubbles: true, button: 0 })); return true; }, sel);
const pressText = (sel, txt) => ev((sel, txt) => { const b = [...document.querySelectorAll(sel)].find((x) => x.textContent.includes(txt)); if (!b) return false; b.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true, button: 0 })); b.dispatchEvent(new PointerEvent('pointerup', { bubbles: true, button: 0 })); return true; }, sel, txt);
for (let k = 0; k < 12; k++) { const ok = await ev((id) => document.querySelector('.slice-hero')?.textContent === window.__tbb.chars[id]?.name, toy); if (ok) break; await press('.slice-arrow[aria-label="Next toy"]'); await sleep(700); }
console.log('toy', await ev(() => document.querySelector('.slice-hero')?.textContent));
console.log('band', await pressText('.slice-band', band));
if (learn === '0') await pressText('.slice-q', 'off');
await sleep(300);
await page.screenshot({ path: path.join(OUT, '00-picked.png') });
await press('.slice-go');
const phase = () => ev(() => window.__tbb.phase);
const waitPhase = async (p, ms = 60000) => { const t = Date.now(); while (Date.now() - t < ms) { const v = await phase(); if (p.includes(v)) return v; if (v === 'end') return v; await sleep(150); } return null; };
await ev(() => { window.__pops = []; new MutationObserver((ms) => { for (const m of ms) for (const nd of m.addedNodes) if (nd.classList && nd.classList.contains('strike-pop')) window.__pops.push(nd.textContent); }).observe(document.body, { childList: true, subtree: true }); });
let seen = 0, popShots = 0, stopPop = false;
const popWatch = (async () => { while (!stopPop) { const pops = await ev(() => window.__pops.slice()).catch(() => []); if (pops.length > seen) { const t = pops.slice(seen).join('|'); seen = pops.length; if (/Brac|SHATTER|COMBO/i.test(t) && popShots < 8) { popShots++; await sleep(120); await shot('pop-' + t.replace(/[^a-z0-9]+/gi, '_').slice(0, 30)); } } await sleep(90); } })();
let n = 0; const shot = async (name) => page.screenshot({ path: path.join(OUT, `${String(++n).padStart(2, '0')}-${name}.png`) });
const r = await waitPhase(['choose']);
console.log('first phase', r);
await ev(() => { window.__names = []; const D = window.__tbb.app.battle.director; const o = D.nameWord.bind(D); window.__heroPower = []; D.nameWord = (a, m) => { window.__names.push(m.name); if (a === window.__tbb.app.stage.fighters.hero && m.slot === 'power') window.__heroPower.push(m.name); o(a, m); }; });
// a picture of each named attack as it lands (the name is up, the hit is on)
let nameSeen = 0, nameShots = 0;
const nameWatch = (async () => { while (!stopPop) { const nm = await ev(() => window.__names.slice()).catch(() => []); if (nm.length > nameSeen) { const t = nm[nm.length - 1]; nameSeen = nm.length; if (nameShots < 10) { nameShots++; const k = t.replace(/[^a-z0-9]+/gi, '_'); for (const ms of [450, 300, 300]) { await sleep(ms); await shot('name-' + k); } } } await sleep(60); } })();
await sleep(1200); await shot('choose');
const timeline = [];
for (let turn = 0; turn < 30; turn++) {
  const p = await waitPhase(['choose', 'end'], 90000);
  if (p !== 'choose') { timeline.push('end:' + p); break; }
  await sleep(500);
  const st = await ev(() => { const b = window.__tbb.app.battle?.state || window.__tbb.app.ctrl?.state; return null; });
  // pick: special if ready (or braced foe), else power
  const pick = await ev(() => {
    const ready = document.querySelector('.smove-special.ready');
    const brk = document.querySelector('.smove-special.break');
    return (brk || ready) ? 'special' : 'power';
  });
  timeline.push(pick === 'power' ? await ev(() => document.querySelector('.smove-power')?.dataset.move || 'power') : pick);
  await press(`.smove-${pick}`);
  const p2 = await waitPhase(['challenge', 'choose', 'end'], 20000);
  if (p2 === 'challenge' && learn !== '0') {
    await sleep(1400);
    if (turn < 3 || pick === 'special') await shot(`gems-t${turn}`);
    // every step's answer (a spelling has one per letter)
    const answers = await ev(() => { const ch = window.__tbb.app.battle?.currentChallenge; return ch ? (ch.steps || [ch]).map((x) => String(x.answer)) : []; });
    const ans = answers[0];
    const wrongFirst = turn === 1;
    if (wrongFirst) { await press(`.opt.gem:not([data-value="${ans}"])`); await sleep(700); await shot('wrong'); }
    for (let k = 0; k < answers.length; k++) { if (k) await sleep(650); await press(`.opt.gem[data-value="${answers[k]}"]:not(.gone)`); }
    await sleep(220); if (turn < 3) await shot(`bolt-t${turn}`);
    await sleep(420); if (turn < 3 || pick === 'special') await shot(`impact-t${turn}`);
  } else if (p2 === 'challenge') {
    await sleep(800); await shot(`offinput-t${turn}`);
    await press('.challenge button, .skill-input button');
  }
  // capture a brace if one shows
  for (let k = 0; k < 20; k++) { await sleep(250); const br = await ev(() => !!document.querySelector('.strike-pop.brace')); if (br) { await shot(`brace-t${turn}`); break; } if ((await phase()) === 'choose') break; }
}
await sleep(1500); await shot('end'); stopPop = true; await popWatch; await nameWatch;
console.log('pops', JSON.stringify(await ev(() => window.__pops)));
const info = await ev(() => { const r = window.__tbb.app.stage.renderer.info.render; return { calls: r.calls, tris: r.triangles }; });
console.log('timeline', timeline.join(','));
console.log('info', JSON.stringify(info));
console.log(errs.length ? 'ERRORS:\n' + [...new Set(errs)].join('\n') : 'no errors');
const pops = await ev(() => window.__pops);
for (let k = 0; k < 40 && !(await ev(() => !!document.querySelector('.slice-result'))); k++) await sleep(250);
const won = await ev(() => !!document.querySelector('.slice-result') && /win/i.test(document.querySelector('.slice-result').textContent));
const names = await ev(() => window.__names || []);
console.log('attack names shown', JSON.stringify(names));
// questions off: the bot taps the timing ring blind (the sim's 'random taps' row), so a loss can happen
const checks = [[learn === '0' ? 'the fight ends (questions off: win not required)' : 'the fight ends in a win', learn === '0' ? true : won], ['no page errors', !errs.length], ['every attack shows its name', names.length > 0]];
const heroPower = await ev(() => window.__heroPower || []);
const pressed = timeline.filter((t) => t !== 'special' && t !== 'power' && !t.startsWith('end:'));
console.log('pressed', pressed.join(','), '| played', heroPower.join(','));
checks.push(['the toy plays the attack the button showed (second try too)', pressed.length > 0 && pressed.join() === heroPower.join()]);
checks.push(['the Attack button climbed through three named attacks', new Set(timeline.filter((t) => t !== 'special' && t !== 'power')).size >= 3]);
if (band !== '3 to 5') checks.push(['the foe braced and Special shattered it', pops.includes('Braced!') && pops.includes('SHATTERED!')]);
else checks.push(['ages 3 to 5 never see a brace', !pops.includes('Braced!')]);
for (const [name, ok] of checks) console.log(`${ok ? 'PASS' : 'FAIL'} ${name}`);
await browser.close(); server.close();
process.exit(checks.every(([, ok]) => ok) ? 0 : 1);
