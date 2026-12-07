// Botic: păstrează aplicația pe telefon ca să meargă și fără internet.
const CACHE = 'botic-v2';
const FILES = ['./', 'index.html', 'manifest.webmanifest', 'qrcode.js', 'fonts/fonts.css',
  'fonts/Sora-latin.woff2', 'fonts/Sora-latin-ext.woff2', 'fonts/NunitoSans-latin.woff2',
  'fonts/NunitoSans-latin-ext.woff2', 'fonts/Caveat-latin.woff2', 'fonts/Caveat-latin-ext.woff2',
  'icons/icon-192.png', 'icons/icon-512.png', 'icons/icon-maskable-512.png', 'icons/apple-touch-icon.png', 'supabase.js', 'config.js'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys()
    .then(keys => Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k))))
    .then(() => self.clients.claim()));
});
self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET' || new URL(req.url).origin !== location.origin) return;
  if (req.mode === 'navigate') {
    // Pagina: întâi rețeaua (ca să vină versiunile noi), apoi copia salvată.
    e.respondWith(fetch(req).then(res => {
      const copy = res.clone(); caches.open(CACHE).then(c => c.put('index.html', copy)); return res;
    }).catch(() => caches.match('index.html')));
    return;
  }
  if (req.url.endsWith('/config.js')) {
    e.respondWith(fetch(req).then(res => { const copy = res.clone(); caches.open(CACHE).then(c => c.put(req, copy)); return res; })
      .catch(() => caches.match(req)));
    return;
  }
  e.respondWith(caches.match(req).then(hit => hit || fetch(req).then(res => {
    if (res.ok) { const copy = res.clone(); caches.open(CACHE).then(c => c.put(req, copy)); }
    return res;
  })));
});
