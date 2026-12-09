/* 和音 PWA 离线缓存
   语音包已从主文档拆出：外壳 index.html 只有 4.44 MB，必缓存；
   audio/*.m4a 共 24,456 个（115.89 MB），走"用到才缓存"——点过、播过的词
   才会进 CacheStorage，不去抢首次加载的配额。

   v1 变更时改 CACHE 名即可触发清理重新缓存。 */
const CACHE = 'heyin-v1';
const SHELL = [
  './',
  './index.html',
  './manifest.json',
  './icon-120.png',
  './icon-152.png',
  './icon-167.png',
  './icon-180.png',
  './icon-192.png',
  './icon-512.png'
];

self.addEventListener('install', function (event) {
  self.skipWaiting();
  event.waitUntil((async function () {
    const cache = await caches.open(CACHE);
    for (const url of SHELL) {
      try { await cache.add(new Request(url, { cache: 'reload' })); } catch (e) { /* 配额不足则跳过 */ }
    }
  })());
});

self.addEventListener('activate', function (event) {
  event.waitUntil((async function () {
    const keys = await caches.keys();
    await Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', function (event) {
  const req = event.request;
  if (req.method !== 'GET') return;
  event.respondWith((async function () {
    const cache = await caches.open(CACHE);
    const hit = await cache.match(req, { ignoreSearch: true });
    if (hit) return hit;
    try {
      const res = await fetch(req);
      if (res && res.ok && res.type !== 'opaque') {
        cache.put(req, res.clone()).catch(function () {});
      }
      return res;
    } catch (e) {
      const fallback = await cache.match('./index.html', { ignoreSearch: true });
      if (fallback) return fallback;
      return new Response('当前处于离线状态', {
        status: 503,
        headers: { 'Content-Type': 'text/plain; charset=utf-8' }
      });
    }
  })());
});
