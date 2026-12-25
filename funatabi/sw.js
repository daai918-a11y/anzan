// 船旅の音声ガイドを端末に保存して、通信なしでも開けるようにする
const CACHE = 'funatabi-v3';
const FILES = ['./', './index.html', './manifest.webmanifest', './voice-k.json', './icon-180.png', './icon-192.png', './icon-512.png'];
self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES.map(f => new Request(f, {cache: 'reload'})))).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  // 同じ置き場所にある暗算アプリの保存分には触らない
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith('funatabi-') && k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(caches.open(CACHE).then(async c => {
    const hit = await c.match(e.request, {ignoreSearch: true});
    // 保存分をすぐ返し、通信できるときは裏で新しい版に入れ替える(ブラウザの一時保存を通さず、毎回GitHubに確かめる)
    const net = fetch(e.request.url, {cache: 'no-cache'}).then(res => { if (res && res.ok) c.put(e.request, res.clone()); return res; });
    if (hit) { net.catch(() => {}); return hit; }
    return net.catch(() => c.match('./index.html'));
  }));
});
