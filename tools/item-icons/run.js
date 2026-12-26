const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const root = __dirname, out = path.join(root, 'out');
fs.mkdirSync(out, { recursive: true });
const only = process.argv.slice(2);
(async () => {
  const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: 600, height: 600 } });
  const errs = []; p.on('pageerror', (e) => errs.push(e.message)); p.on('console', (m) => { if (m.type() === 'error' || m.type() === 'warning') errs.push(m.text()); });
  await p.route('http://icons.local/**', (r) => {
    const f = path.join(root, decodeURIComponent(new URL(r.request().url()).pathname));
    if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: 'nf' });
    r.fulfill({ body: fs.readFileSync(f), contentType: f.endsWith('.js') ? 'application/javascript' : 'text/html' });
  });
  await p.goto('http://icons.local/index.html');
  await p.waitForFunction(() => window.ready === true, null, { timeout: 60000 }).catch(() => {});
  if (errs.length) console.log('page errors', errs.slice(0, 5));
  const names = only.length ? only : await p.evaluate(() => window.itemNames);
  for (const n of names) {
    try {
      const url = await p.evaluate((n) => window.renderItem(n), n);
      fs.writeFileSync(path.join(out, n + '.png'), Buffer.from(url.split(',')[1], 'base64'));
    } catch (e) { console.log('FAIL', n, e.message.split('\n')[0]); }
  }
  console.log('rendered', names.length, errs.length ? errs.slice(-3) : '');
  await b.close();
})();
