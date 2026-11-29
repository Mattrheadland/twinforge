// Offline support. The page itself is network-first (so updates arrive when
// online); everything else is cache-first. CACHE changes on every build.
//
// One worker per folder. The live game sits at the site root and the previews
// sit in folders under it (/quick/, /fight/, /port/ ...), so the root worker's
// scope covers every preview too. To keep a preview from ever replacing the
// live game's offline copy:
//  - each worker keeps its own cache, named after its folder, and only ever
//    deletes its own old caches;
//  - each worker only answers for pages that sit directly in its folder, and
//    for files those pages ask for. A page in a subfolder (a preview) goes
//    straight to the network, or to that folder's own worker if it has one.
const CACHE = 'tbb-202611290524';
const CORE = ['./', './index.html', './three-43f7083786.js', './manifest.webmanifest', './words.json', './icons/apple-touch-icon.png', './icons/icon-192.png', './icons/icon-512.png'];

const SCOPE = new URL(self.registration.scope).pathname; // e.g. /twinforge/ or /twinforge/quick/
const MINE = 'tf:' + SCOPE + ':'; // every cache this folder's worker has made starts with this
const NAME = MINE + CACHE;
const PAGE = new URL('./index.html', self.registration.scope).href;

// A page belongs to this folder when it sits directly in it (no further folder in its path).
const ownPath = (p) => p.startsWith(SCOPE) && !p.slice(SCOPE.length).includes('/');
const ownUrl = (u) => {
  try {
    const url = new URL(u);
    return url.origin === location.origin && ownPath(url.pathname);
  } catch {
    return false;
  }
};

// Caches from before this change were named just 'tbb-<build>'. Only the root
// worker ever made them, so a worker removes one only if it holds this folder's
// own page; a preview's worker never touches the live game's.
const isOldOwnCache = async (key) => {
  if (!/^tbb-\d+$/.test(key)) return false;
  const c = await caches.open(key);
  return !!(await c.match(PAGE, { ignoreSearch: true }));
};

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(NAME).then((c) => c.addAll(CORE)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', (e) => {
  e.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(
          keys.map(async (k) => {
            if ((k.startsWith(MINE) && k !== NAME) || (await isOldOwnCache(k))) await caches.delete(k);
          })
        )
      )
      .then(() => self.clients.claim())
  );
});

const fromCache = (req) =>
  caches.open(NAME).then((c) =>
    c.match(req).then(
      (hit) =>
        hit ||
        fetch(req).then((res) => {
          if (res.ok) {
            const copy = res.clone();
            c.put(req, copy);
          }
          return res;
        })
    )
  );

self.addEventListener('fetch', (e) => {
  const req = e.request;
  const url = new URL(req.url);
  if (req.method !== 'GET' || url.origin !== location.origin) return;

  if (req.mode === 'navigate') {
    if (!ownPath(url.pathname)) return; // a preview's page: not ours to save
    const rest = url.pathname.slice(SCOPE.length);
    const key = rest === '' || rest === 'index.html' ? PAGE : url.origin + url.pathname;
    e.respondWith(
      fetch(req)
        .then((res) => {
          if (res.ok) {
            const copy = res.clone();
            caches.open(NAME).then((c) => c.put(key, copy));
          }
          return res;
        })
        .catch(() => caches.open(NAME).then((c) => c.match(key, { ignoreSearch: true }).then((hit) => hit || c.match(PAGE, { ignoreSearch: true }))))
    );
    return;
  }

  // A file: answer only when one of this folder's own pages asked for it. The
  // referrer says which page that was; when it's missing, ask which page
  // (client) made the request.
  if (req.referrer) {
    if (!ownUrl(req.referrer)) return;
    e.respondWith(fromCache(req));
    return;
  }
  e.respondWith(
    (e.clientId ? self.clients.get(e.clientId) : Promise.resolve(null))
      .catch(() => null)
      .then((client) => (client && ownUrl(client.url) ? fromCache(req) : fetch(req)))
  );
});
