// 内観スキャンを端末に保存して、通信なしでも開けるようにする
const CACHE = 'naikan-v8b';
const FILES = ['./', './index.html', './manifest.webmanifest', './icon-192.png', './icon-512.png', './apple-touch-icon.png'];
self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES.map(f => new Request(f, {cache: 'reload'})))).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  // 同じ置き場所にある他のアプリ(暗算・クルーズ・電気・船旅)の保存分には触らない
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith('naikan-') && k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(caches.open(CACHE).then(async c => {
    const hit = await c.match(e.request, {ignoreSearch: true});
    // 保存分をすぐ返し、通信できるときは裏で新しい版に入れ替える
    const net = fetch(e.request.url, {cache: 'no-cache'}).then(res => { if (res && res.ok) c.put(e.request, res.clone()); return res; });
    if (hit) { net.catch(() => {}); return hit; }
    return net.catch(() => e.request.mode === 'navigate' ? c.match('./index.html') : new Response('', {status: 503}));
  }));
});
