// Headless check of the recorded audio (Nov 28): after a tap the sound effects load, Emma speaks a
// question joined from pieces through the game's audio (not the phone voice), music plays from its
// file, and ?synth goes back to the old synthesized audio. Usage: npm run build && node test/audio-e2e.mjs
import chromium from '@sparticuz/chromium';
import puppeteer from 'puppeteer-core';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { SAMPLES, MOVE_SAMPLES, FIGHTER_SOUNDS, sampleFiles } from '../src/audio/recorded.js';

const root = path.resolve('dist');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.mp3': 'audio/mpeg' };
const server = http.createServer((req, res) => {
  let p = decodeURIComponent(req.url.split('?')[0]);
  if (p.endsWith('/')) p += 'index.html';
  const f = path.join(root, p);
  if (!f.startsWith(root) || !fs.existsSync(f)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(res);
}).listen(0);
const URL0 = `http://localhost:${server.address().port}/`;
let failed = 0;
const check = (name, ok, extra = '') => { if (!ok) failed++; console.log(`${ok ? 'PASS' : 'FAIL'} ${name} ${extra}`); };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const browser = await puppeteer.launch({ executablePath: await chromium.executablePath(), args: [...chromium.args.filter((a) => a !== '--single-process'), '--disable-dev-shm-usage', '--autoplay-policy=no-user-gesture-required'], headless: true });
async function open(q = '') {
  const page = await browser.newPage();
  await page.setViewport({ width: 874, height: 402, deviceScaleFactor: 1, isMobile: true, hasTouch: true, isLandscape: true });
  await page.evaluateOnNewDocument(() => { window.__TBB_TEST__ = true; });
  const reqs = [], errors = [];
  page.on('request', (r) => reqs.push(new URL(r.url()).pathname));
  page.on('pageerror', (e) => errors.push(e.message));
  await page.goto(URL0 + q, { waitUntil: 'load' });
  await sleep(1500);
  await page.mouse.click(10, 10); // the tap that starts the game's audio
  await sleep(4000);
  return { page, reqs, errors };
}

{
  const { page, reqs, errors } = await open();
  const st = await page.evaluate(() => { const a = window.__tbb.app.audio; return { state: a.ctx && a.ctx.state, samples: a.samples.size }; });
  check('the game audio starts on a tap', st.state === 'running', st.state);
  check('the recorded sound effects load (30 files)', st.samples >= 30, String(st.samples));
  check('the cheers and battle calls are fetched ahead', reqs.filter((r) => r.includes('/voice/emma/c/')).length >= 20);
  // a question that only exists as pieces: it must come from Emma's clips, not the phone voice
  const before = reqs.filter((r) => r.includes('/voice/emma/c/')).length;
  await page.evaluate(() => {
    window.__phoneLines = 0;
    if (window.speechSynthesis) { const sp = window.speechSynthesis.speak.bind(window.speechSynthesis); window.speechSynthesis.speak = (u) => { window.__phoneLines++; sp(u); }; }
    window.__tbb.say('What is 47 + 38?');
  });
  await sleep(2500);
  const after = reqs.filter((r) => r.includes('/voice/emma/c/')).length;
  const phone = await page.evaluate(() => window.__phoneLines);
  check('Emma says a question joined from recorded pieces', after - before >= 3 && phone === 0, `clips fetched ${after - before}, phone-voice lines ${phone}`);
  const names = Object.keys(SAMPLES);
  const silent = await page.evaluate((ns) => ns.filter((n) => !window.__tbb.app.audio.playSample(n, 2)), names);
  check(`every one of the ${names.length} sound effects plays its recorded version`, silent.length === 0, silent.join(', '));
  // move sounds load per fighter, not after the first tap
  const coreCount = sampleFiles().size;
  const early = await page.evaluate(() => [...window.__tbb.app.audio.samples.keys()].filter((f) => f === 'rex-roar' || f === 'huff-puff').length);
  check(`only the ${coreCount} core sound files load after the first tap (no move sounds yet)`, early === 0, String(early));
  const reqBefore = reqs.filter((r) => r.includes('/sfx/')).length;
  await page.evaluate(() => window.__tbb.app.audio.loadFor(['rex', 'payne']));
  await sleep(2500);
  const pair = await page.evaluate(() => { const a = window.__tbb.app.audio; return ['rexRoar', 'rexCannon', 'orbitalStrike', 'halberdHum'].filter((n) => a.playSample(n)).length; });
  const fetched = reqs.filter((r) => r.includes('/sfx/')).length - reqBefore;
  check('a battle loads just its two fighters\' move sounds', pair === 4 && fetched >= 6 && fetched <= 8, `ready ${pair}/4, files fetched ${fetched}`);
  await page.evaluate((ids) => window.__tbb.app.audio.loadFor(ids), Object.keys(FIGHTER_SOUNDS));
  await sleep(4000);
  const moves = Object.keys(MOVE_SAMPLES);
  const silentMoves = await page.evaluate((ns) => ns.filter((n) => !window.__tbb.app.audio.playSample(n)), moves);
  check(`every one of the ${moves.length} character move sounds plays its recorded version`, silentMoves.length === 0, silentMoves.join(', '));
  const orphan = moves.filter((n) => !Object.values(FIGHTER_SOUNDS).flat().includes(n));
  check('every move sound belongs to a fighter', orphan.length === 0, orphan.join(', '));
  await sleep(300);
  await page.evaluate(() => window.__tbb.app.audio.sfx('hit'));
  await page.evaluate(() => window.__tbb.app.audio.play('title'));
  await sleep(2500);
  const mus = await page.evaluate(() => { const c = window.__tbb.app.audio.current; return c && { name: c.name, file: !!c.src, loopEnd: c.src && c.src.loopEnd, dur: c.src && c.src.buffer.duration }; });
  check('title music plays from its recorded file, looping', mus && mus.file && mus.loopEnd > 14.9 && mus.loopEnd < 15.1, JSON.stringify(mus));
  check('no page errors', errors.length === 0, errors.join(' | '));
  await page.close();
}
{
  const { page } = await open('?synth');
  await page.evaluate(() => window.__tbb.app.audio.play('title'));
  await sleep(1500);
  const mus = await page.evaluate(() => { const a = window.__tbb.app.audio; return { synth: !!(a.current && a.current.timer), samples: a.samples.size }; });
  check('?synth plays the old synthesized music and loads no sound files', mus.synth && mus.samples === 0, JSON.stringify(mus));
  await page.close();
}
await browser.close();
server.close();
process.exit(failed ? 1 : 0);
