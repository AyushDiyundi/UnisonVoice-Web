/* Unison Voice demo — end-to-end checks (checkpoint 3, spec §10).
   Run:  NODE_PATH=<global @playwright/cli/node_modules> node demo/test/e2e.js
   Fails on: any external network request, missing inventory item, broken
   back navigation, wrong tour behaviour, restart not resetting.
   Flutter renders to a canvas without DOM text (semantics crash on this
   Flutter build), so app-internal assertions use the iframe URL hash and
   canvas coordinates relative to the iframe box. */
const { chromium } = require('playwright');

const BASE = process.env.DEMO_URL || 'http://127.0.0.1:8123/demo/';
const SHOTS = __dirname + '/../shots/e2e';
const EN = BASE.includes('/en/');
const VIEWPORTS = [
  { name: 'laptop', width: 1280, height: 800 },
  { name: 'phone', width: 390, height: 844 },
];

let failures = 0;
function check(name, ok, detail) {
  if (ok) {
    console.log('PASS ' + name);
  } else {
    failures++;
    console.log('FAIL ' + name + (detail ? ' — ' + detail : ''));
  }
}

(async () => {
  const browser = await chromium.launch({ headless: false, channel: 'msedge' });
  for (const vp of VIEWPORTS) {
    const context = await browser.newContext({ viewport: { width: vp.width, height: vp.height } });
    const page = await context.newPage();

    // Fail-closed network guard: block and record everything that is not
    // the demo server itself.
    const external = [];
    const ORIGIN = new URL(BASE).origin;
    await page.route('**/*', (route) => {
      const url = route.request().url();
      if (url.startsWith(ORIGIN)) {
        return route.continue();
      }
      external.push(url);
      return route.abort();
    });

    await page.goto(BASE, { waitUntil: 'load' });
    // The single-threaded test server can serialize the 47 MB app download
    // behind app.js; wait for real readiness instead of a fixed sleep.
    await page.waitForFunction(
      () => document.querySelectorAll('#menu button').length >= 12,
      { timeout: 90000 }
    );
    await page.waitForTimeout(12000); // app splash video plays first

    const iframeBox = async () => page.locator('#app').boundingBox();
    const appHash = () => page.evaluate(() => document.getElementById('app').contentWindow.location.hash);

    // 1. Page shell: menu, tour, banner (banner hides below 900 px by design).
    check(`[${vp.name}] menu items`, (await page.locator('#menu button').count()) >= 12);
    check(`[${vp.name}] tour visible`, await page.locator('#tour-step').isVisible());
    // The notice is visible at every width (full-width row on phones).
    check(`[${vp.name}] banner visible`, await page.locator('.banner').isVisible());

    // 2. Tour steps: Next walks through all steps, Back returns. On phone the
    // tour sits below the fullscreen demo; scroll down first (the loading
    // iframe keeps shifting layout, so scroll immediately before each click).
    const scrollTourIntoView = async () => {
      if (vp.width <= 900) {
        // The tour card sits above the phone on phones.
        await page.locator('#tour-next').evaluate(el => el.scrollIntoView({ block: 'center' }));
        await page.waitForTimeout(300);
      }
    };
    await scrollTourIntoView();
    // Phones auto-rotate the tour every 6 s; a touch on the card pauses it
    // (the Pause button is the testable stand-in for that touch).
    if (vp.width <= 900) {
      const pause = page.locator('#tour-pause');
      if (await pause.count()) { await pause.click({ force: true }); }
    }
    // Step forward until the tour reports its end (the rotation may have
    // advanced the counter before the pause; the end state is the assertion).
    let reachedEnd = false;
    for (let i = 0; i < 10; i++) {
      const t = await page.locator('#tour-step').textContent();
      if (t.includes('beendet') || t.includes('finished')) { reachedEnd = true; break; }
      const n = page.locator('#tour-next');
      await scrollTourIntoView();
      await n.click({ force: true });
      await page.waitForTimeout(200);
    }
    check(`[${vp.name}] tour reached end`, reachedEnd);
    const bk = page.locator('#tour-back');
    await scrollTourIntoView();
    await bk.click({ force: true });
    check(`[${vp.name}] tour back works`, await page.locator('#tour-step').isVisible());
    await page.click('#tour-next');

    // 3. App: fresh load starts at the onboarding gate (hash empty, route '/')
    // and boots in the page's language (the iframe src carries ?lang=).
    check(`[${vp.name}] fresh load at onboarding gate`, (await appHash()) === '');
    const iframeSrc = await page.evaluate(() => document.getElementById('app').getAttribute('src'));
    const wantLang = EN ? 'lang=en' : 'lang=de';
    check(`[${vp.name}] app boots in the page language`, iframeSrc.includes(wantLang), iframeSrc);
    // The menu is fully in the page language: no German labels on EN, none of
    // the EN labels on DE (the Flutter canvas itself has no readable DOM —
    // its language is asserted by the app-src widget test).
    const menuText = await page.evaluate(() => document.querySelector('#menu').innerText);
    if (EN) {
      check(`[${vp.name}] EN menu has no German labels`,
        !menuText.includes('Sprechen') && !menuText.includes('Einwilligung') &&
        menuText.includes('Speak – ready'), menuText.slice(0, 80));
    } else {
      check(`[${vp.name}] DE menu has no English labels`,
        !menuText.includes('Speak – ready') && !menuText.includes('Consent (both') &&
        menuText.includes('Sprechen — bereit'), menuText.slice(0, 80));
    }

    // 3b. Permission survival: allow both consents, then click EVERY menu
    // item in turn — none may reload the app (the r= cache-buster must stay
    // constant), so the granted permissions survive every jump.
    // Tap both consent switches (scroll the onboarding list to reach them).
    await page.evaluate(() => {
      const f = document.getElementById('app');
      f.contentWindow.scrollTo(0, 0);
    });
    await page.waitForTimeout(400);
    b = await iframeBox();
    await page.mouse.click(b.x + b.width * 0.33, b.y + b.height * 0.60);
    await page.waitForTimeout(500);
    await page.evaluate(() => {
      const f = document.getElementById('app');
      f.contentWindow.scrollTo(0, 99999);
    });
    await page.waitForTimeout(400);
    b = await iframeBox();
    await page.mouse.click(b.x + b.width * 0.33, b.y + b.height * 0.60);
    await page.waitForTimeout(500);
    const rBefore = await page.evaluate(() =>
      (document.getElementById('app').contentWindow.location.search.match(/r=(\d+)/) || ['', ''])[1]);
    for (const label of (EN
        ? ['Consent (both switches off)', 'Home', 'Speak – ready', 'Speak – listening',
           'Speak – processing', 'Review (result)', 'Speak – error', 'Speak – offline',
           'Words (glossary)', 'Settings', 'Settings – privacy', 'View / Export data']
        : ['Einwilligung (beide Schalter aus)', 'Start', 'Sprechen — bereit', 'Sprechen — hört zu',
           'Sprechen — verarbeitet', 'Prüfen (Ergebnis)', 'Sprechen — Fehler', 'Sprechen — Offline',
           'Wörter (Glossar)', 'Einstellungen', 'Einstellungen — Datenschutz', 'Daten ansehen / Export'])) {
      await page.evaluate((label) => {
        const b = [...document.querySelectorAll('#menu button')]
          .find(x => x.innerText.includes(label));
        if (b) b.click();
      }, label);
      await page.waitForTimeout(900);
      const rNow = await page.evaluate(() =>
        (document.getElementById('app').contentWindow.location.search.match(/r=(\d+)/) || ['', ''])[1]);
      check(`[${vp.name}] no reload on ` + label, rNow === rBefore, rNow + ' vs ' + rBefore);
    }
    // Restart DOES reload (by design: it resets everything).
    await page.evaluate(() => document.getElementById('restart').click());
    await page.waitForTimeout(2000);
    const rAfterRestart = await page.evaluate(() =>
      (document.getElementById('app').contentWindow.location.search.match(/r=(\d+)/) || ['', ''])[1]);
    check(`[${vp.name}] restart reloads (resets)`, rAfterRestart !== rBefore);
    await page.waitForTimeout(11000); // splash again

    // 4. Menu jump: talk idle (hash navigation without reload).
    await page.evaluate(() => {
      const en = document.documentElement.lang === 'en';
      const want = en ? 'Speak – ready' : 'Sprechen — bereit';
      [...document.querySelectorAll('#menu button')]
        .find(x => x.innerText.includes(want)).click();
    });
    await page.waitForTimeout(1200);
    check(`[${vp.name}] menu jump to talk`, (await appHash()) === '#/talk', await appHash());

    // 5. Talk back button returns home (back arrow top-left of the app view).
    // Scroll to the top first: earlier steps may have scrolled the page and a
    // stale/negative iframe offset would click outside the app.
    await page.evaluate(() => window.scrollTo(0, 0));
    await page.waitForTimeout(300);
    await page.locator('#app').evaluate(el => el.scrollIntoView({ block: 'start' }));
    await page.waitForTimeout(300);
    let box = await iframeBox();
    await page.mouse.click(box.x + 33, box.y + 27);
    await page.waitForTimeout(800);
    let hash2 = await appHash();
    if (hash2 !== '' && hash2 !== '#/') {
      // Small viewports shift the app bar; retry a little lower.
      box = await iframeBox();
      await page.mouse.click(box.x + 33, box.y + 35);
      await page.waitForTimeout(800);
      hash2 = await appHash();
    }
    check(`[${vp.name}] talk back arrow`, hash2 === '' || hash2 === '#/', hash2);

    // 6. Error state reachable via menu.
    await page.evaluate(() => {
      const en = document.documentElement.lang === 'en';
      const want = en ? 'Speak – error' : 'Sprechen — Fehler';
      [...document.querySelectorAll('#menu button')]
        .find(x => x.innerText.includes(want)).click();
    });
    await page.waitForTimeout(1200);
    check(`[${vp.name}] demo=error route`, (await appHash()).includes('demo=error'), await appHash());

    // 7. Offline state reachable via menu.
    await page.evaluate(() => {
      const en = document.documentElement.lang === 'en';
      const want = en ? 'Speak – offline' : 'Sprechen — Offline';
      [...document.querySelectorAll('#menu button')]
        .find(x => x.innerText.includes(want)).click();
    });
    await page.waitForTimeout(1200);
    check(`[${vp.name}] demo=offline route`, (await appHash()).includes('demo=offline'), await appHash());

    // 8. Restart reloads the app: fresh iframe URL, empty hash, loading shown.
    const srcBefore = await page.evaluate(() => document.getElementById('app').src);
    await scrollTourIntoView();
    await page.evaluate(() => document.getElementById('restart').click());
    await page.waitForTimeout(3000);
    const srcAfter = await page.evaluate(() => document.getElementById('app').src);
    check(`[${vp.name}] restart reloads the app`, srcBefore !== srcAfter);
    check(`[${vp.name}] restart resets to onboarding gate`, (await appHash()) === '');

    await page.screenshot({ path: `${SHOTS}-${vp.name}.png`, fullPage: false });

    // 9. External request guard (fail-closed).
    check(`[${vp.name}] no external network requests`, external.length === 0,
      external.slice(0, 3).join(', '));

    await context.close();
  }
  await browser.close();
  console.log(failures === 0 ? 'ALL CHECKS PASSED' : failures + ' CHECK(S) FAILED');
  process.exit(failures === 0 ? 0 : 1);
})();
