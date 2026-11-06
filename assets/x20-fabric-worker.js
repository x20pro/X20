/* X20 FABRIC — worker node program.
   Spawned by the X20 Modules Fabric lab as a real Web Worker.
   Job protocol: postMessage({ id, from, to }) → replies
   { id, count, ms } where count = number of primes in [from, to]
   computed by trial division in this worker thread. */
'use strict';
function isPrime(n) {
  if (n < 2) return false;
  if (n % 2 === 0) return n === 2;
  var limit = Math.floor(Math.sqrt(n));
  for (var i = 3; i <= limit; i += 2) if (n % i === 0) return false;
  return true;
}
self.addEventListener('message', function (e) {
  var d = e.data || {};
  var from = Math.max(2, parseInt(d.from, 10) || 2);
  var to = Math.max(from, parseInt(d.to, 10) || from);
  var t0 = Date.now();
  var count = 0;
  for (var n = from; n <= to; n++) if (isPrime(n)) count++;
  self.postMessage({ id: d.id, from: from, to: to, count: count, ms: Date.now() - t0 });
});
