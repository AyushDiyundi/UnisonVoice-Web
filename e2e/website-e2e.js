/* Unison Voice website — checkpoint 3 test pass.
   Run: NODE_PATH=<global @playwright/cli/node_modules> node demo/test/website-e2e.js
   Covers: all 12 pages × 6 widths × 2 orientations × 3 engines (Chromium via
   system Edge, Playwright Firefox, Playwright WebKit); internal link check;
   fail-closed external-request guard; demo banner visible at every width;
   keyboard reachability of the skip link. */
const { chromium, firefox, webkit } = require('playwright');

const BASE = process.env.SITE_URL || 'http://127.0.0.1:8123/';
const PAGES = [
  '', 'projekt.html', 'demo/', 'team.html', 'kontakt.html', 'impressum.html',
  'en/index.html', 'en/project.html', 'en/demo/', 'en/team.html', 'en/contact.html', 'en/legal.html',
];
const WIDTHS = [360, 390, 768, 1024, 1440, 1920];
const ENGINES = [
  ['chromium', chromium.launch.bind(chromium, { channel: 'msedge' })],
  ['firefox', firefox.launch.bind(firefox)],
  ['webkit', webkit.launch.bind(webkit)],
];

let failures = 0;
function check(name, ok, detail) {
  if (!ok) { failures++; console.log('FAIL ' + name + (detail ? ' — ' + detail : '')); }
}

(async () => {
  for (const [engineName, launch] of ENGINES) {
    const browser = await launch();
    for (const width of WIDTHS) {
      for (const [w, h, orient] of [[width, 900, 'portrait'], [900, Math.max(600, Math.round(width * 0.6)), 'landscape']]) {
        const context = await browser.newContext({ viewport: { width: w, height: h } });
        const page = await context.newPage();
        const external = [];
        await page.route('**/*', (route) => {
          const url = route.request().url();
          if (url.startsWith(BASE)) return route.continue();
          external.push(url);
          return route.abort();
        });

        for (const path of PAGES) {
          const resp = await page.goto(BASE + path, { waitUntil: 'load', timeout: 20000 });
          check(`[${engineName} ${w} ${orient}] ${path || '/'} loads`, !!resp && resp.ok() && resp.status() === 200,
            resp && resp.status());
          if (path === 'demo/' || path === 'en/demo/') {
            // demo banner must be visible at every width (item 2)
            const banner = page.locator('.banner').first();
            check(`[${engineName} ${w} ${orient}] ${path || '/'} demo banner visible`, await banner.isVisible());
          }
        }

        // external-request guard across the whole crawl of this viewport
        check(`[${engineName} ${w} ${orient}] no external requests`, external.length === 0,
          external.slice(0, 2).join(', '));
        await context.close();
      }
    }
    await browser.close();
    console.log('engine done: ' + engineName);
  }

  // Chromium-only extras: link check + keyboard skip link + lang switch target.
  const browser = await chromium.launch({ channel: 'msedge' });
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
  const page = await context.newPage();
  const external = [];
  await page.route('**/*', (route) => {
    const url = route.request().url();
    if (url.startsWith(BASE)) return route.continue();
    external.push(url);
    return route.abort();
  });

  const seen = new Set();
  for (const path of PAGES) {
    await page.goto(BASE + path, { waitUntil: 'load' });
    const hrefs = await page.evaluate(() =>
      [...document.querySelectorAll('a[href]')]
        .map((a) => a.getAttribute('href'))
        .filter((h) => h && !h.startsWith('http') && !h.startsWith('#'))
    );
    for (const href of hrefs) {
      const target = new URL(href, BASE + path).pathname.replace(/index\.html$/, '');
      const key = target.replace(/^\/?/, '');
      if (seen.has(key)) continue;
      seen.add(key);
      const r = await page.request.get(BASE + key);
      check(`link ${key} (from ${path || '/'})`, r.status() === 200, r.status());
    }
  }

  await page.goto(BASE, { waitUntil: 'load' });
  await page.keyboard.press('Tab');
  const focused = await page.evaluate(() => document.activeElement && document.activeElement.className);
  check('skip link is first tab stop', focused === 'skip', focused);

  check('no external requests (extras)', external.length === 0, external.slice(0, 2).join(', '));
  await browser.close();

  console.log(failures === 0 ? 'ALL CHECKS PASSED' : failures + ' CHECK(S) FAILED');
  process.exit(failures === 0 ? 0 : 1);
})();
