// Root worker for the live game page. The game itself (Godot, under ./port/vN/) has its
// own worker. This one keeps only the small root page for offline launches, and clears the
// old three.js game's root caches. It answers only for pages directly in the root folder.
const SCOPE = new URL(self.registration.scope).pathname;
const MINE = 'tf:' + SCOPE + ':';
const NAME = MINE + 'godot-root-1';
const PAGES = ['./', './index.html', './manifest.webmanifest'];
const ownPath = (p) => p.startsWith(SCOPE) && !p.slice(SCOPE.length).includes('/');

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(NAME).then((c) => c.addAll(PAGES)).catch(() => {}).then(() => self.skipWaiting()));
});
self.addEventListener('activate', (e) => {
  e.waitUntil(caches.keys()
    .then((keys) => Promise.all(keys.filter((k) => k.startsWith(MINE) && k !== NAME).map((k) => caches.delete(k))))
    .then(() => self.clients.claim()));
});
self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== location.origin || !ownPath(url.pathname)) return;
  e.respondWith(fetch(req).then((res) => {
    if (res.ok) { const copy = res.clone(); caches.open(NAME).then((c) => c.put(req, copy)); }
    return res;
  }).catch(() => caches.match(req, { ignoreSearch: true }).then((hit) => hit || caches.match('./index.html'))));
});
