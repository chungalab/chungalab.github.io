// Bump VERSION whenever you change a file.
const VERSION = 'v6';
const CACHE = 'workout-tracker-' + VERSION;
const FILES = ['./', 'index.html', 'manifest.webmanifest', 'icon-192.png', 'icon-512.png', 'icon-maskable-512.png'];

// A response is only worth keeping if it is a real, complete page from this
// site — not a carrier "no bundle" page, a redirect, or an error.
const good = res => res && res.ok && !res.redirected && res.type === 'basic';

// Give the network a few seconds, then stop waiting. With no bundle the
// connection often hangs instead of failing, which used to leave a blank screen.
const withTimeout = (p, ms) => Promise.race([p, new Promise((_, rej) => setTimeout(() => rej(new Error('timeout')), ms))]);

self.addEventListener('install', e => e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES))));
self.addEventListener('activate', e => e.waitUntil(
  caches.keys().then(keys => Promise.all(keys.filter(k => k.startsWith('workout-tracker-') && k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim())
));
self.addEventListener('message', e => { if (e.data === 'skip') self.skipWaiting(); });

self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);

  // Google Fonts: use the saved copy; if there is none and the network is slow, skip the font.
  if (/fonts\.(googleapis|gstatic)\.com$/.test(url.hostname)) {
    e.respondWith(caches.match(req).then(hit => hit || withTimeout(fetch(req), 3000).then(res => {
      if (res && (res.ok || res.type === 'opaque')) { const copy = res.clone(); caches.open(CACHE).then(c => c.put(req, copy)); }
      return res;
    }).catch(() => Response.error())));
    return;
  }
  if (url.origin !== location.origin) return;

  // The app page: open the saved copy straight away, refresh it quietly in
  // the background when the network is good. Works with no data at all.
  if (req.mode === 'navigate') {
    const refresh = fetch(req).then(res => {
      if (good(res) && (res.headers.get('content-type') || '').includes('text/html')) {
        const copy = res.clone();
        caches.open(CACHE).then(c => c.put('index.html', copy));
      }
      return res;
    });
    e.respondWith(caches.match('index.html').then(hit => {
      if (hit) { e.waitUntil(refresh.catch(() => {})); return hit; }
      return withTimeout(refresh, 8000);
    }));
    return;
  }

  e.respondWith(caches.match(req, { ignoreSearch: true }).then(hit => hit || fetch(req).then(res => {
    if (good(res)) { const copy = res.clone(); caches.open(CACHE).then(c => c.put(req, copy)); }
    return res;
  })));
});
