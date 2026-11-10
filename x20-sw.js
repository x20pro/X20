/* X20 service worker — ROOT scope.
   Lives beside index.html so its scope covers the whole app: it can
   control the page, serve the offline shell, and satisfy the browser's
   installability requirement (a fetch-handling service worker for the
   start URL) so the browser's own install offer can fire.
   Live data (explorers, prices, Supabase) is never cached — cross-origin
   and API traffic always goes to the network. */
'use strict';
var CACHE = 'x20-shell-v60';
var SHELL = [
  './',
  'index.html',
  'assets/manifest.webmanifest',
  'assets/icon-192.png',
  'assets/icon-512.png',
  'assets/logo-icon.jpg',
  'assets/logo.jpg',
  'assets/x20-character.jpg'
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
  if (req.mode === 'navigate') {
    /* App page: network first so a fresh deploy wins; the cached shell
       serves when the network is unreachable. */
    e.respondWith(
      fetch(req).then(function (res) {
        if (res && res.ok) {
          var copy = res.clone();
          caches.open(CACHE).then(function (c) { c.put('index.html', copy); }).catch(function () { });
        }
        return res;
      }).catch(function () {
        return caches.match('index.html', { ignoreSearch: true });
      })
    );
    return;
  }
  e.respondWith(
    caches.match(req, { ignoreSearch: true }).then(function (hit) {
      if (hit) return hit;
      return fetch(req).then(function (res) {
        if (res && res.ok && /\.(?:html|webmanifest|png|jpe?g|js|css)$/i.test(url.pathname)) {
          var copy = res.clone();
          caches.open(CACHE).then(function (c) { c.put(req, copy); }).catch(function () { });
        }
        return res;
      });
    })
  );
});
