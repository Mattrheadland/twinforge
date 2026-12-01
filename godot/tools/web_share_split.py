#!/usr/bin/env python3
"""Move a web export's big, rarely changing downloads into a shared folder, named by
what's inside them, so a new version of the game only downloads what changed.

Run after exporting and after web_offline_patch.py:
    python3 godot/tools/web_share_split.py <export-dir>

The export dir holds index.html, index.wasm, index.pck (the game's code and screens),
art.pck (the three starter toys' models and textures, and the sounds: the ArtFirst
preset), rest.pck (the other nine toys: the ArtRest preset) and board.pck.
Afterwards it holds index.html, index.pck and the small files, and <export-dir>/shared/
holds engine-<hash>.wasm (with its two audio worklets), art-<hash>.pck, rest-<hash>.pck
and board-<hash>.pck. The engine starts once the engine, the code and the first art pack
are in; on a first visit the rest follows in the background (autoload/packs.gd). publish.sh copies shared/ to port/shared/ on the site, where every
version finds it, and the service worker keeps those files across versions.

A pack's hash is taken over its file list (each file's path and the md5 the pack
stores for it), so two exports of the same art get the same name even if the pack's
bytes are laid out differently. The engine's hash is over its bytes.
"""
import hashlib, json, pathlib, re, shutil, struct, sys

d = pathlib.Path(sys.argv[1])
shared = d / "shared"
shared.mkdir(exist_ok=True)


def pck_hash(p: pathlib.Path) -> str:
    with open(p, "rb") as f:
        assert f.read(4) == b"GDPC", p
        ver = struct.unpack("<I", f.read(4))[0]
        f.read(16)  # engine version, flags
        f.read(8)   # file base
        diro = struct.unpack("<Q", f.read(8))[0] if ver >= 3 else 0
        f.read(64)
        if diro:
            f.seek(diro)
        n = struct.unpack("<I", f.read(4))[0]
        rows = []
        for _ in range(n):
            ln = struct.unpack("<I", f.read(4))[0]
            path = f.read(ln).rstrip(b"\0").decode()
            f.read(16)  # offset, size
            md5 = f.read(16).hex()
            f.read(4)
            # the exporter rewrites these on every export: they describe the whole
            # project, not this pack's art
            if path.endswith(("project.binary", "uid_cache.bin", "global_script_class_cache.cfg")) or "/.godot/exported/" in "/" + path:
                continue
            rows.append(path + " " + md5)
    return hashlib.sha256("\n".join(sorted(rows)).encode()).hexdigest()[:12]


def file_hash(p: pathlib.Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()[:12]


eng = "engine-" + file_hash(d / "index.wasm")
names = {
    "wasm": eng + ".wasm",
    "assets": "art-" + pck_hash(d / "art.pck") + ".pck",
    "rest": "rest-" + pck_hash(d / "rest.pck") + ".pck",
    "board": "board-" + pck_hash(d / "board.pck") + ".pck",
}
shutil.move(d / "index.wasm", shared / names["wasm"])
for w in ("audio.worklet.js", "audio.position.worklet.js"):
    shutil.copy(d / ("index." + w), shared / (eng + "." + w))  # the local copies stay: the worker's install lists them
shutil.move(d / "art.pck", shared / names["assets"])
shutil.move(d / "rest.pck", shared / names["rest"])
shutil.move(d / "board.pck", shared / names["board"])

# --- index.html: the engine, the art pack and the board pack come from ../shared/
html = (d / "index.html").read_text()
m = re.search(r"const GODOT_CONFIG = (\{.*?\});", html)
cfg = json.loads(m.group(1))
cfg["executable"] = "../shared/" + eng
cfg["mainPack"] = "index.pck"
cfg["fileSizes"] = {
    "index.pck": (d / "index.pck").stat().st_size,
    "../shared/" + names["wasm"]: (shared / names["wasm"]).stat().st_size,
    "../shared/" + names["assets"]: (shared / names["assets"]).stat().st_size,
}
html = html.replace(m.group(0), "const GODOT_CONFIG = " + json.dumps(cfg, separators=(",", ":")) + ";")

HOOK = """const engine = new Engine(GODOT_CONFIG);
// TwinForge (tools/web_share_split.py): the engine, the art pack and the board pack live in
// ../shared/ under names that change only when they do, so a new version reuses them.
window.tfBoardPck = '../shared/%(board)s';
const TF_ART = '../shared/%(assets)s';
const TF_REST = '../shared/%(rest)s';
// On a first visit, let this folder's service worker take the page before anything big is
// fetched, so the downloads are saved and the next visit (or the next version) reuses them.
const tfWorker = (async () => {
	try {
		if (!('serviceWorker' in navigator) || !window.isSecureContext) return;
		const mine = (w) => w && w.scriptURL === new URL(GODOT_CONFIG.serviceWorker, location.href).href;
		if (mine(navigator.serviceWorker.controller)) return;
		await navigator.serviceWorker.register(GODOT_CONFIG.serviceWorker);
		await new Promise((done) => {
			navigator.serviceWorker.addEventListener('controllerchange', done, { once: true });
			setTimeout(done, 3000);
		});
	} catch (e) {}
})();
{
	const startGame = engine.startGame.bind(engine);
	engine.startGame = (o) => tfWorker.then(async () => {
		// the first art pack (starter toys, sounds) downloads alongside the engine and the
		// code pack, and the engine starts once all three are in (packs.gd mounts the art
		// first thing). The rest of the toys come with them when the phone has them saved;
		// otherwise they download once the game is running, while the child plays.
		let restSaved = false;
		try { restSaved = !!(await caches.match(new URL(TF_REST, location.href).href)); } catch (e) {}
		const art = [engine.preloadFile(TF_ART, '/tmp/tf_assets.pck')];
		if (restSaved) art.push(engine.preloadFile(TF_REST, '/tmp/tf_rest.pck'));
		else window.tfRest = { state: 'wait', got: 0, total: 0, err: '' };
		const start = engine.start;
		engine.start = (...a) => Promise.all(art).then(() => start.apply(engine, a)).then((r) => {
			if (!restSaved) tfFetchRest();
			return r;
		});
		return startGame(o);
	});
}
// The rest of the toys, fetched in the background and handed straight to the game's file
// system (like the board pack, scenes/board/board.gd), retried until it lands.
function tfFetchRest() {
	const st = window.tfRest;
	st.state = 'run';
	(async () => {
		const r = await fetch(new URL(TF_REST, location.href).href);
		if (!r.ok) throw new Error('server said ' + r.status);
		st.total = +(r.headers.get('content-length') || 0);
		st.got = 0;
		const rd = r.body.getReader();
		let buf = st.total > 0 ? new Uint8Array(st.total) : null, parts = [];
		for (;;) {
			const { done, value } = await rd.read();
			if (done) break;
			if (buf && st.got + value.length <= buf.length) buf.set(value, st.got);
			else { if (buf) { parts.push(buf.subarray(0, st.got)); buf = null; } parts.push(value); }
			st.got += value.length;
		}
		if (!buf) { buf = new Uint8Array(st.got); let o = 0; for (const p of parts) { buf.set(p, o); o += p.length; } parts = null; }
		else if (st.got < buf.length) throw new Error('download stopped at ' + st.got + ' of ' + buf.length);
		engine.copyToFS('/tmp/tf_rest.pck', buf.buffer);
		buf = null;
		st.state = 'done';
	})().catch((e) => {
		st.state = 'fail';
		st.err = String((e && e.message) || e).slice(0, 120);
		setTimeout(tfFetchRest, 5000);
	});
}""" % names
assert html.count("const engine = new Engine(GODOT_CONFIG);") == 1
html = html.replace("const engine = new Engine(GODOT_CONFIG);", HOOK)
(d / "index.html").write_text(html)

# --- the service worker: keep ../shared/ files across versions
sw = d / "index.service.worker.js"
src = sw.read_text()
assert "TF_SHARED" not in src, "already split"
src = src.replace('const CACHEABLE_FILES = ["index.wasm","index.pck"];', 'const CACHEABLE_FILES = ["index.pck"];')
assert 'const CACHEABLE_FILES = ["index.pck"];' in src
SHARED = """// TwinForge (tools/web_share_split.py): the engine, art and board packs live in ../shared/
// and are kept in one cache that outlives this version, so the next version reuses what
// didn't change. Files no version here names any more are dropped when this one starts.
const TF_SHARED = 'TwinForge-shared:' + new URL(self.registration.scope).pathname.replace(/v\\d+\\/$/, '');
const TF_SHARED_FILES = %s;
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => {
	event.waitUntil((async () => {
		try {
			const c = await caches.open(TF_SHARED);
			for (const r of await c.keys()) {
				if (!TF_SHARED_FILES.some((f) => r.url.endsWith('/shared/' + f))) await c.delete(r);
			}
			for (const k of await caches.keys()) {
				if (k.startsWith('TwinForge-board:')) await caches.delete(k);   // board.pck copies from before the shared folder
			}
		} catch (e) {}
		await self.clients.claim();
	})());
});
self.addEventListener('fetch', (event) => {
	const req = event.request;
	if (req.method !== 'GET') return;
	const url = new URL(req.url);
	if (url.origin !== location.origin || !/\\/shared\\/[^/]+$/.test(url.pathname)) return;
	event.stopImmediatePropagation();
	event.respondWith((async () => {
		let cache = null;
		try {
			cache = await caches.open(TF_SHARED);
			const hit = await cache.match(url.href, { ignoreSearch: true });
			if (hit) return hit;
		} catch (e) {}
		const res = await fetch(req);
		if (res.ok && cache) {
			// saving can fail on a phone short of storage; that must never stop the game loading
			const copy = res.clone();
			event.waitUntil(cache.put(url.href, copy).catch(() => {}));
		}
		return res;
	})().catch(() => fetch(req)));
});

""" % json.dumps(sorted([names["wasm"], names["assets"], names["rest"], names["board"], eng + ".audio.worklet.js", eng + ".audio.position.worklet.js"]))
sw.write_text(SHARED + src)
print(json.dumps(names))
