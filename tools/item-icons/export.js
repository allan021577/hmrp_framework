const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const root = __dirname, out = path.join(root, 'glb');
fs.mkdirSync(out, { recursive: true });
const only = process.argv.slice(2);
(async () => {
  const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage();
  const errs = []; p.on('pageerror', (e) => errs.push(e.message));
  await p.route('http://icons.local/**', (r) => {
    const f = path.join(root, decodeURIComponent(new URL(r.request().url()).pathname));
    if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: 'nf' });
    r.fulfill({ body: fs.readFileSync(f), contentType: f.endsWith('.js') ? 'application/javascript' : 'text/html' });
  });
  await p.goto('http://icons.local/index.html');
  await p.waitForFunction(() => window.ready === true, null, { timeout: 60000 }).catch(() => {});
  if (errs.length) console.log('page errors', errs);
  const names = only.length ? only : await p.evaluate(() => window.itemNames);
  for (const n of names) {
    try {
      const r = await p.evaluate((n) => window.exportItem(n), n);
      fs.writeFileSync(path.join(out, n + '.glb'), Buffer.from(r.glb, 'base64'));
      fs.writeFileSync(path.join(out, n + '.json'), JSON.stringify({ groundY: r.groundY, radius: r.radius, dist: r.dist }));
    } catch (e) { console.log('FAIL', n, e.message.split('\n')[0]); }
  }
  console.log('exported', names.length);
  await b.close();
})();
