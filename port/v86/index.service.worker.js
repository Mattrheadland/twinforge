// TwinForge (tools/web_share_split.py): the engine, art and board packs live in ../shared/
// and are kept in one cache that outlives this version, so the next version reuses what
// didn't change. Files no version here names any more are dropped when this one starts.
const TF_SHARED = 'TwinForge-shared:' + new URL(self.registration.scope).pathname.replace(/v\d+\/$/, '');
const TF_SHARED_FILES = ["art-edec4226282d.pck", "board-f595557fff62.pck", "engine-fc74679e3b97.audio.position.worklet.js", "engine-fc74679e3b97.audio.worklet.js", "engine-fc74679e3b97.wasm", "rest-5b1ff5229efa.pck"];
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
	if (url.origin !== location.origin || !/\/shared\/[^/]+$/.test(url.pathname)) return;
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

// TwinForge: keep music and voice (which live at the site root) for offline play.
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

// This service worker is required to expose an exported Godot project as a
// Progressive Web App. It provides an offline fallback page telling the user
// that they need an Internet connection to run the project if desired.
// Incrementing CACHE_VERSION will kick off the install event and force
// previously cached resources to be updated from the network.
/** @type {string} */
const CACHE_VERSION = '1796327415|11988753';
/** @type {string} */
const TF_FOLDER = new URL(self.registration.scope).pathname.replace(/v\d+\/$/, '');
const CACHE_PREFIX = 'TwinForge-' + TF_FOLDER + '-sw-cache-';
const CACHE_NAME = CACHE_PREFIX + CACHE_VERSION;
/** @type {string} */
const OFFLINE_URL = 'index.offline.html';
/** @type {boolean} */
const ENSURE_CROSSORIGIN_ISOLATION_HEADERS = false;
// Files that will be cached on load.
/** @type {string[]} */
const CACHED_FILES = ["index.html","index.js","index.offline.html","index.icon.png","index.apple-touch-icon.png","index.audio.worklet.js","index.audio.position.worklet.js"];
// Files that we might not want the user to preload, and will only be cached on first load.
/** @type {string[]} */
const CACHEABLE_FILES = ["index.pck"];
const FULL_CACHE = CACHED_FILES.concat(CACHEABLE_FILES);

self.addEventListener('install', (event) => {
	event.waitUntil(caches.open(CACHE_NAME).then((cache) => cache.addAll(CACHED_FILES)));
});

self.addEventListener('activate', (event) => {
	event.waitUntil(caches.keys().then(
		function (keys) {
			// Remove old caches.
			return Promise.all(keys.filter((key) => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME).map((key) => caches.delete(key)));
		}
	).then(function () {
		// Enable navigation preload if available.
		return ('navigationPreload' in self.registration) ? self.registration.navigationPreload.enable() : Promise.resolve();
	}));
});

/**
 * Ensures that the response has the correct COEP/COOP headers
 * @param {Response} response
 * @returns {Response}
 */
function ensureCrossOriginIsolationHeaders(response) {
	if (response.headers.get('Cross-Origin-Embedder-Policy') === 'require-corp'
		&& response.headers.get('Cross-Origin-Opener-Policy') === 'same-origin') {
		return response;
	}

	const crossOriginIsolatedHeaders = new Headers(response.headers);
	crossOriginIsolatedHeaders.set('Cross-Origin-Embedder-Policy', 'require-corp');
	crossOriginIsolatedHeaders.set('Cross-Origin-Opener-Policy', 'same-origin');
	const newResponse = new Response(response.body, {
		status: response.status,
		statusText: response.statusText,
		headers: crossOriginIsolatedHeaders,
	});

	return newResponse;
}

/**
 * Calls fetch and cache the result if it is cacheable
 * @param {FetchEvent} event
 * @param {Cache} cache
 * @param {boolean} isCacheable
 * @returns {Response}
 */
async function fetchAndCache(event, cache, isCacheable) {
	// Use the preloaded response, if it's there
	/** @type { Response } */
	let response = await event.preloadResponse;
	if (response == null) {
		// Or, go over network.
		response = await self.fetch(event.request);
	}

	if (ENSURE_CROSSORIGIN_ISOLATION_HEADERS) {
		response = ensureCrossOriginIsolationHeaders(response);
	}

	if (isCacheable) {
		// And update the cache
		cache.put(event.request, response.clone());
	}

	return response;
}

self.addEventListener(
	'fetch',
	/**
	 * Triggered on fetch
	 * @param {FetchEvent} event
	 */
	(event) => {
		const isNavigate = event.request.mode === 'navigate';
		const url = event.request.url || '';
		const referrer = event.request.referrer || '';
		const base = referrer.slice(0, referrer.lastIndexOf('/') + 1);
		const local = url.startsWith(base) ? url.replace(base, '') : '';
		const isCacheable = FULL_CACHE.some((v) => v === local) || (base === referrer && base.endsWith(CACHED_FILES[0]));
		if (isNavigate || isCacheable) {
			event.respondWith((async () => {
				// Try to use cache first
				const cache = await caches.open(CACHE_NAME);
				if (isNavigate) {
					// Check if we have full cache during HTML page request.
					/** @type {Response[]} */
					const fullCache = await Promise.all(FULL_CACHE.map((name) => cache.match(name)));
					const missing = fullCache.some((v) => v === undefined);
					if (missing) {
						try {
							// Try network if some cached file is missing (so we can display offline page in case).
							const response = await fetchAndCache(event, cache, isCacheable);
							return response;
						} catch (e) {
							// And return the hopefully always cached offline page in case of network failure.
							console.error('Network error: ', e); // eslint-disable-line no-console
							return caches.match(OFFLINE_URL);
						}
					}
				}
				let cached = await cache.match(event.request);
				if (cached != null) {
					if (ENSURE_CROSSORIGIN_ISOLATION_HEADERS) {
						cached = ensureCrossOriginIsolationHeaders(cached);
					}
					return cached;
				}
				// Try network if don't have it in cache.
				const response = await fetchAndCache(event, cache, isCacheable);
				return response;
			})());
		} else if (ENSURE_CROSSORIGIN_ISOLATION_HEADERS) {
			event.respondWith((async () => {
				let response = await fetch(event.request);
				response = ensureCrossOriginIsolationHeaders(response);
				return response;
			})());
		}
	}
);

self.addEventListener('message', (event) => {
	// No cross origin
	if (event.origin !== self.origin) {
		return;
	}
	const id = event.source.id || '';
	const msg = event.data || '';
	// Ensure it's one of our clients.
	self.clients.get(id).then(function (client) {
		if (!client) {
			return; // Not a valid client.
		}
		if (msg === 'claim') {
			self.skipWaiting().then(() => self.clients.claim());
		} else if (msg === 'clear') {
			caches.delete(CACHE_NAME);
		} else if (msg === 'update') {
			self.skipWaiting().then(() => self.clients.claim()).then(() => self.clients.matchAll()).then((all) => all.forEach((c) => c.navigate(c.url)));
		}
	});
});

