// Browser check for the full-width mega menus, the large footer and the photo bands (web app, before and after sign-in).
//   node scripts/e2e-mega.mjs [webBase] [screenshotDir]
// Needs API + web running on the demo database (scripts/dev-restart.sh).
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium, devices } = require('playwright');
import { webLogin } from './e2e-suites.mjs';

const WEB = process.argv[2] ?? 'http://localhost:3000';
const SHOTS = process.argv[3];
const API = process.env.API_URL ?? 'http://localhost:4000';
const results = [];
const check = (ok, name) => { results.push([ok, name]); if (!ok) throw new Error(`FAILED: ${name}`); };
const shot = async (page, n) => SHOTS && page.screenshot({ path: `${SHOTS}/mega-${n}.png` });
async function imagesLoaded(loc) {
  return loc.evaluateAll((imgs) => imgs.every((i) => i.complete && i.naturalWidth > 0));
}
async function waitImages(page, sel) { await page.waitForFunction((s) => [...document.querySelectorAll(s)].every((i) => i.complete), sel, { timeout: 15000 }); }

async function checkMenus(page, label) {
  const triggers = page.locator('.cz-mm-trigger:visible');
  const n = await triggers.count();
  check(n >= 5, `${label}: ${n} mega-menu triggers`);
  const vw = page.viewportSize().width;
  const hrefs = new Set();
  for (let i = 0; i < n; i++) {
    const t = triggers.nth(i);
    const name = (await t.innerText()).trim();
    await t.click();
    const panel = page.locator('.cz-mm-panel');
    await panel.waitFor();
    const box = await panel.boundingBox();
    check(box.width >= vw - 260, `${label}: "${name}" panel is full width (${Math.round(box.width)} of ${vw}px)`);
    const links = panel.locator('a.cz-mm-link');
    const thumbs = panel.locator('.cz-mm-thumb img');
    check((await links.count()) >= 3 && (await thumbs.count()) === (await links.count()), `${label}: "${name}" has ${await links.count()} links, each with a thumbnail`);
    await waitImages(page, '.cz-mm-panel img');
    check(await imagesLoaded(panel.locator('img')), `${label}: "${name}" feature photo and thumbnails load`);
    for (const h of await panel.locator('a').evaluateAll((as) => as.map((a) => a.getAttribute('href')))) hrefs.add(h);
    if (i === 0 || name === 'Money') await page.waitForTimeout(450)
    if (i === 0 || name === 'Money') await shot(page, `${label}-${name.toLowerCase().replace(/\W+/g, '-')}`);
    await page.keyboard.press('Escape');
    await page.locator('.cz-mm-panel').waitFor({ state: 'detached' });
  }
  // Every menu link opens a real page.
  const bad = [];
  // Every menu link opens a real page with content (a heading), not an empty shell.
  const probe = await page.context().newPage();
  for (const h of hrefs) {
    const r = await probe.goto(WEB + h, { waitUntil: 'domcontentloaded' });
    if (!r || r.status() >= 400) { bad.push(`${h} → ${r?.status()}`); continue; }
    const ok = await probe.waitForFunction(() => (document.querySelector('h1')?.textContent ?? '').trim().length > 1, null, { timeout: 15000 }).then(() => true, () => false);
    if (!ok) bad.push(`${h} → no heading`);
  }
  await probe.close();
  check(bad.length === 0, `${label}: all ${hrefs.size} menu links open a page with content${bad.length ? ` (${bad.join(', ')})` : ''}`);
  return hrefs;
}

async function checkFooter(page, label, signedIn) {
  const foot = page.locator('[data-footer]');
  await foot.scrollIntoViewIfNeeded();
  await waitImages(page, '.cz-bigfoot-brands img');
  check((await foot.locator('.cz-bigfoot-brands img').count()) === 12 && await imagesLoaded(foot.locator('.cz-bigfoot-brands img')), `${label}: footer shows 12 Unite business logos`);
  // Social icons: links only for what admins set (WhatsApp falls back to Unite's contact number); the rest are shown as
  // "coming soon" without a link — never placeholder URLs. App store buttons are links only once a store page is set.
  const site = await (await page.request.get(API + '/v1/public/site')).json();
  const set = Object.entries(site.social ?? {}).filter(([, v]) => !!v).map(([k]) => k);
  const links = set.length + (set.includes('whatsapp') ? 0 : 1);
  check((await foot.locator('[data-social] a').count()) === links, `${label}: footer links ${links} social network(s)`);
  check((await foot.locator('[data-social] [data-pending]').count()) === 7 - links && (await foot.locator('[data-social] [data-pending] a, [data-social] [data-pending][href]').count()) === 0, `${label}: other networks show as "coming soon" without links`);
  const stores = Object.values(site.apps ?? {}).filter(Boolean).length;
  check((await foot.locator('[data-apps] a').count()) === stores && (await foot.locator('[data-apps] [data-pending]').count()) === 2 - stores, `${label}: app store buttons are links only when set`);
  check((await foot.getByRole('navigation', { name: 'Your account' }).count()) === (signedIn ? 1 : 0), `${label}: footer ${signedIn ? 'adds' : 'hides'} the "Your account" column`);
  await shot(page, `${label}-footer`);
}

const browser = await chromium.launch();
let failed = false;
try {
  // ── Before sign-in, desktop ─────────────────────────────────────────────
  const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  const page = await ctx.newPage();
  const errors = []; page.on('pageerror', (e) => errors.push(e.message));
  await page.goto(WEB + '/');
  await page.locator('.cz-mm-trigger').first().hover();
  await page.locator('.cz-mm-panel').waitFor();
  check(true, 'public: hovering a menu opens its panel');
  await page.mouse.move(700, 800); await page.locator('.cz-mm-panel').waitFor({ state: 'detached' });
  await checkMenus(page, 'public');
  await page.locator('.cz-mm-trigger', { hasText: 'Company' }).click();
  await page.locator('.cz-mm-panel a.cz-mm-link', { hasText: 'About' }).click();
  await page.waitForURL(/\/about$/);
  check(await page.locator('.cz-mm-panel').count() === 0, 'public: picking a link navigates and closes the menu');
  await checkFooter(page, 'public', false);
  for (const [path, crumb] of [['/club/terms', 'Terms'], ['/verify-certificate', 'Verify a certificate'], ['/store/offers', 'Offers']]) {
    await page.goto(WEB + path);
    const band = page.locator('[data-pathband]');
    await band.waitFor();
    check((await band.locator('[aria-current="page"]').innerText()) === crumb && await imagesLoaded(band.locator('img')), `public: ${path} has a photo band with breadcrumbs`);
  }
  await shot(page, 'public-band');
  check(errors.length === 0, `public: no page errors${errors.length ? ` (${errors.join('; ')})` : ''}`);

  // ── Before sign-in, phone ───────────────────────────────────────────────
  const m = await browser.newContext({ ...devices['iPhone 13'] });
  const mp = await m.newPage();
  await mp.goto(WEB + '/');
  check(!(await mp.locator('.cz-mm-trigger').first().isVisible()), 'phone: desktop triggers hidden');
  await mp.locator('.cz-ph-burger').click();
  await mp.locator('.cz-ph-drawer').waitFor();
  check(await mp.locator('.cz-ph-quick [data-deals-nav]').count() === 1, 'phone: menu opens full screen with Business deals first');
  await mp.locator('.cz-mma-group summary', { hasText: 'Unite businesses' }).click();
  const ml = mp.locator('.cz-mma-group[open] a.cz-mm-link');
  check((await ml.count()) >= 10, `phone: accordion lists ${await ml.count()} businesses with thumbnails`);
  await shot(mp, 'phone-menu');
  const over = await mp.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
  check(over <= 1, 'phone: no horizontal scroll');
  await mp.locator('.cz-ph-burger').click();
  await mp.locator('.cz-ph-drawer').waitFor({ state: 'hidden' });
  await checkFooter(mp, 'phone', false);

  // ── After sign-in, desktop ──────────────────────────────────────────────
  const a = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  const ap = await a.newPage();
  const aerr = []; ap.on('pageerror', (e) => aerr.push(e.message));
  await webLogin(ap, WEB, 'asha@voltepc.example');
  await ap.locator('.cz-mm-bar').waitFor();
  await checkMenus(ap, 'app');
  await checkFooter(ap, 'app', true);
  await ap.goto(WEB + '/earnings');
  await ap.locator('.cz-mm-bar').waitFor();
  check(await ap.locator('.cz-mm-trigger[data-active]', { hasText: 'Money' }).count() === 1, 'app: the current section is highlighted in the bar');
  // Live-site updates: header tools, slim sidebar, dashboard, Collab start page, sentence case.
  await ap.goto(WEB + '/dashboard'); await ap.locator('.v5-hero').waitFor();
  check(await ap.locator('.cz-sidebar[data-rail]').count() === 0, 'live: sidebar starts with labels');
  await ap.locator('.cz-rail-btn').click();
  check(await ap.locator('.cz-sidebar[data-rail]').count() === 1, 'live: rail button folds it to a slim icon rail');
  await ap.locator('.cz-rail-btn').click();
  check(/Turn resources into/.test(await ap.locator('.v5-hero h1').innerText()), 'live: dashboard hero');
  check(await ap.locator('.v5-plan').count() === 1 && await ap.locator('.v5-tiles').getByText('Launch').count() === 1, 'live: action plan and Launch tile');
  await ap.locator('.v5-tile-more').click();
  check(await ap.locator('.cz-apps-menu[open] .cz-apps-grid a').count() >= 10, 'live: More modules opens the apps grid');
  await ap.keyboard.press('Escape');
  await ap.locator('.cz-ai-btn').click(); await ap.locator('#cz-ai-q').fill('Buy cables together in bulk');
  check((await ap.locator('.cz-ai-hint').innerText()).includes('Demand pool'), 'live: AI Assistant routes a request to the right tool');
  await ap.locator('#cz-ai-q').press('Enter'); await ap.waitForURL(/\/pools\/new/);
  await ap.locator('.cz-account > summary').click();
  check(await ap.locator('.cz-account-panel').getByText('Sign out').count() === 1, 'live: account menu');
  await ap.keyboard.press('Escape');
  await ap.locator('.cz-new > summary').click();
  check(await ap.locator('.cz-new-panel a').count() === 8, 'live: New menu lists 8 things to create');
  await ap.keyboard.press('Escape');
  await ap.goto(WEB + '/collab/have-need'); await ap.locator('[data-journey]').waitFor();
  check(await ap.locator('.cz-pathway').count() === 3 && await ap.locator('.cz-journey-steps li').count() === 8, 'live: Collab pathways and journey');
  await ap.goto(WEB + '/earnings'); await ap.locator('h1').first().waitFor();
  check((await ap.locator('h1').first().innerText()) === 'Partner earnings overview', 'live: sentence-case headings');
  await ap.locator('.cz-topsearch input').fill('solar'); await ap.keyboard.press('Enter'); await ap.waitForURL(/\/search\?q=solar/);
  check(true, 'live: header search opens results');
  check(aerr.length === 0, `app: no page errors${aerr.length ? ` (${aerr.join('; ')})` : ''}`);
} catch (e) { failed = true; console.log(`✗ ${e.message.split('\n').slice(0, 4).join(' | ')}`); }
finally { await browser.close(); }
for (const [ok, n] of results) console.log(`  ${ok ? '✓' : '✗'} ${n}`);
process.exit(failed ? 1 : 0);
