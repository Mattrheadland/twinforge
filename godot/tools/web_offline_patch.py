#!/usr/bin/env python3
"""Patch a Godot web export's service worker for the TwinForge preview folders.

Run after exporting:  python3 godot/tools/web_offline_patch.py <export-dir>

1. Godot names its caches after the project, so every Godot build on the site
   would share one cache prefix and delete each other's offline copies. Give
   this build a prefix of its own preview folder instead (/port/ for
   /port/v2/), so a newer /port/vN replaces the older one's copy and nothing
   else's.
2. Music and voice live at the site root, outside the export folder, so Godot's
   worker never saves them. Save each music or voice file the game plays, so
   it plays offline next time. The voice-manifest probe uses HEAD requests;
   answer those from the saved copy too.
3. Opening the folder itself (/port/v2/) offline gets the saved index.html.
4. The party board's art, board.pck next to index.pck, is fetched by the game
   the first time the board opens, so Godot's worker doesn't know it. Save it
   on that first fetch (one copy per build; older builds' copies are dropped),
   so the board opens offline too.
"""
import pathlib, sys

FOLDER = r"""const TF_FOLDER = new URL(self.registration.scope).pathname.replace(/v\d+\/$/, '');
const CACHE_PREFIX = 'TwinForge-' + TF_FOLDER + '-sw-cache-';"""

AUDIO = r"""// TwinForge: keep music and voice (which live at the site root) for offline play.
const TF_AUDIO_CACHE = 'TwinForge-audio:' + new URL(self.registration.scope).pathname.replace(/v\d+\/$/, '');
const TF_AUDIO = /\/(music|voice)\/.+\.(mp3|ogg|json)$/;
self.addEventListener('fetch', (event) => {
	const req = event.request;
	const url = new URL(req.url);
	// Godot's worker saves the page as index.html, so opening the folder itself
	// (/port/v2/) offline found nothing. Answer it with the saved index.html.
	if (req.mode === 'navigate' && url.pathname.endsWith('/') && req.url.startsWith(self.registration.scope)) {
		event.stopImmediatePropagation();
		event.respondWith(fetch(req).catch(async () => (await caches.match(new URL('index.html', url).href, { ignoreSearch: true })) || caches.match(new URL('index.offline.html', url).href)));
		return;
	}
	if (req.method === 'GET' && url.origin === location.origin && url.pathname.endsWith('/board.pck') && req.url.startsWith(self.registration.scope)) {
		event.stopImmediatePropagation();
		// Answer from the saved copy if there is one. Otherwise hand the download to the
		// game straight away (so its progress bar moves and a slow phone connection doesn't
		// wait for the whole file first), and save a copy alongside. Saving can fail on a
		// phone that is short of storage; that must never stop the board loading.
		const name = 'TwinForge-board:' + new URL(self.registration.scope).pathname + ':' + CACHE_VERSION;   // per build: a re-export never serves an old board.pck
		event.respondWith((async () => {
			try {
				const hit = await (await caches.open(name)).match(url.href, { ignoreSearch: true });
				if (hit) return hit;
			} catch (e) {}
			const res = await fetch(req);
			if (res.ok) {
				const copy = res.clone();
				event.waitUntil((async () => {
					try {
						for (const k of await caches.keys()) {
							if (k.startsWith('TwinForge-board:' + TF_FOLDER) && k !== name) await caches.delete(k);   // drop older builds' copies first, to make room
						}
						await (await caches.open(name)).put(url.href, copy);
					} catch (e) {}
				})());
			}
			return res;
		})().catch(() => fetch(req)));
		return;
	}
	if (url.origin !== location.origin || !TF_AUDIO.test(url.pathname) || (req.method !== 'GET' && req.method !== 'HEAD')) return;
	event.respondWith((async () => {
		const cache = await caches.open(TF_AUDIO_CACHE);
		try {
			const res = req.method === 'HEAD' ? await fetch(url.href, { method: 'HEAD' }) : await fetch(req);
			if (res.ok && req.method === 'GET') cache.put(url.href, res.clone());
			return res;
		} catch (e) {
			const hit = await cache.match(url.href, { ignoreMethod: true, ignoreSearch: true });
			if (hit) return req.method === 'HEAD' ? new Response(null, { status: 200, headers: hit.headers }) : hit;
			throw e;
		}
	})());
});

"""

sw = pathlib.Path(sys.argv[1]) / "index.service.worker.js"
src = sw.read_text()
if "TF_AUDIO_CACHE" in src:
    sys.exit("already patched")
start = src.index("const CACHE_PREFIX = '")
end = src.index(";", start) + 1
src = src[:start] + FOLDER + src[end:]
sw.write_text(AUDIO + src)
print("patched", sw)
