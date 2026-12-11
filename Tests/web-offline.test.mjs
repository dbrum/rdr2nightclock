import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';

function worker() {
  const events = {};
  const deleted = [];
  const cached = new Map();
  const added = [];
  const scope = 'https://example.test/rdr2nightclock/';
  const sandbox = {
    URL,
    self: { registration: {scope}, addEventListener: (type, fn) => events[type] = fn, skipWaiting: () => Promise.resolve(), clients: {claim: () => Promise.resolve()} },
    caches: {
      open: async () => ({addAll: async urls => added.push(...urls)}),
      keys: async () => [`rdr2nightclock:${scope}:old`, 'other-app-cache', 'rdr2nightclock:https://example.test/another/:old'],
      delete: async key => deleted.push(key),
      match: async key => cached.get(typeof key === 'string' ? key : key.url)
    },
    fetch: async () => {throw new Error('Network unavailable');}
  };
  vm.runInNewContext(fs.readFileSync(new URL('../web/sw.js', import.meta.url), 'utf8'), sandbox);
  return {events, deleted, cached, added, scope};
}
test('precache includes every required local asset under the app scope', async () => {
  const w = worker(); let pending;
  w.events.install({waitUntil: p => pending = p}); await pending;
  for (const url of w.added) {
    const relative = new URL(url).pathname.replace('/rdr2nightclock/', '') || 'index.html';
    assert.ok(fs.existsSync(new URL(`../web/${relative}`, import.meta.url)), relative);
  }
  assert.ok(w.added.includes(w.scope + 'app.js'));
  assert.ok(w.added.includes(w.scope + 'clock.js'));
});
test('cache cleanup preserves other GitHub Pages applications', async () => {
  const w = worker(); let pending;
  w.events.activate({waitUntil: p => pending = p}); await pending;
  assert.deepEqual(w.deleted, [`rdr2nightclock:${w.scope}:old`]);
});
test('an offline navigation returns the cached app shell', async () => {
  const w = worker(); let response;
  w.cached.set(w.scope + 'index.html', 'cached clock page');
  w.events.fetch({request:{url:w.scope,method:'GET',mode:'navigate'},respondWith:p=>response=p});
  assert.equal(await response, 'cached clock page');
});
test('offline scripts come from cache and external requests are not intercepted', async () => {
  const w = worker(); let response;
  w.cached.set(w.scope + 'clock.js', 'cached clock calculation');
  w.events.fetch({request:{url:w.scope+'clock.js',method:'GET',mode:'cors'},respondWith:p=>response=p});
  assert.equal(await response, 'cached clock calculation');
  let intercepted = false;
  w.events.fetch({request:{url:'https://other.test/app.js',method:'GET',mode:'cors'},respondWith:()=>intercepted=true});
  assert.equal(intercepted, false);
});
test('manifest and icon dimensions are consistent and portable', () => {
  const manifest=JSON.parse(fs.readFileSync(new URL('../web/manifest.webmanifest',import.meta.url),'utf8'));
  assert.equal(manifest.start_url,'./');
  assert.equal(manifest.scope,'./');
  assert.equal(manifest.display,'standalone');
  for (const icon of manifest.icons) {
    const png=fs.readFileSync(new URL('../web/'+icon.src,import.meta.url));
    assert.equal(`${png.readUInt32BE(16)}x${png.readUInt32BE(20)}`,icon.sizes);
  }
});
