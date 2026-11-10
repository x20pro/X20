/* X20 service worker — offline shell caching.
   Lives under assets/, so it caches the app shell files it can reach
   (the page, manifest, icons and images) and serves them cache-first
   for repeat opens. API / explorer / price traffic is never cached —
   live data always comes from the network. */
'use strict';
var CACHE = 'x20-shell-v60';
var SHELL = [
  '../index.html',
  './manifest.webmanifest',
  './icon-192.png',
  './icon-512.png',
  './logo-icon.jpg',
  './logo.jpg',
  './x20-character.jpg'
];
self.addEventListener('install', function (e) {
  e.waitUntil(
    caches.open(CACHE).then(function (c) {
      return Promise.all(SHELL.map(function (u) {
        return c.add(u).catch(function () { /* one missing file must not fail the install */ });
      }));
    }).then(function () { return self.skipWaiting(); })
  );
});
self.addEventListener('activate', function (e) {
  e.waitUntil(
    caches.keys().then(function (keys) {
      return Promise.all(keys.map(function (k) { if (k !== CACHE) return caches.delete(k); }));
    }).then(function () { return self.clients.claim(); })
  );
});
self.addEventListener('fetch', function (e) {
  var req = e.request;
  if (req.method !== 'GET') return;
  var url;
  try { url = new URL(req.url); } catch (err) { return; }
  if (url.origin !== self.location.origin) return; /* live data: network only */
  e.respondWith(
    caches.match(req, { ignoreSearch: true }).then(function (hit) {
      if (hit) return hit;
      return fetch(req).then(function (res) {
        if (res && res.ok && (req.mode === 'navigate' || /\.(?:html|webmanifest|png|jpe?g|js)$/i.test(url.pathname))) {
          var copy = res.clone();
          caches.open(CACHE).then(function (c) { c.put(req, copy); }).catch(function () { });
        }
        return res;
      });
    })
  );
});
