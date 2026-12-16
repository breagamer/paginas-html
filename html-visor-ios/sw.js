const version = 'html-visor-ios-v1';
const assets = ['./','./index.html','./manifest.webmanifest','./picker.js','./visor.js',
  './icon-180.png','./icon-192.png','./icon-512.png'].map(s => new URL(s,self.location).href);
self.addEventListener('install', event => event.waitUntil(
  caches.open(version).then(cache => cache.addAll(assets)).then(() => self.skipWaiting())
));
self.addEventListener('activate', event => event.waitUntil((async () => {
  for (const k of await caches.keys()) {
    if (k.startsWith('html-visor-ios-') && k !== version) await caches.delete(k);
  }
  await self.clients.claim();
})()));
self.addEventListener('fetch', event => {
  const req = event.request;
  if (req.method !== 'GET' || !assets.includes(req.url)) return;
  event.respondWith(caches.open(version).then(async cache => (await cache.match(req)) || fetch(req)));
});
