const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { JSDOM } = require('jsdom');
const path = 'Zorro Extension/Resources/';
const flush = () => new Promise(r => setImmediate(r));
function setup(t, language = 'en', responder = async () => ({ ok: true, estimates: true, enabled: true, pending: 0 }), page = 'settings.html') {
  const dom = new JSDOM(fs.readFileSync(path + page, 'utf8'), { runScripts: 'outside-only' });
  t.after(() => dom.window.close());
  let changed;
  const requests = [];
  dom.window.browser = { i18n: { getUILanguage: () => language }, runtime: { getManifest: () => ({ version: '1.2.0' }), sendMessage: m => { requests.push(m); return responder(m); } },
    storage: { onChanged: { addListener: fn => { changed = fn; } } } };
  dom.window.eval(fs.readFileSync(path + 'popup.js', 'utf8'));
  return { window: dom.window, document: dom.window.document, requests,
    change: state => changed({ rydState: { newValue: state } }, 'local') };
}
test('popup provides Russian and English fallback, privacy and a safe source link', async t => {
  for (const language of ['ru-RU', 'en-US', 'ja']) {
    const env = setup(t, language); await flush();
    assert.equal(env.document.documentElement.lang, language.startsWith('ru') ? 'ru' : 'en');
    assert.equal(env.document.querySelector('#enabled').checked, true);
    assert.equal(env.document.querySelector('#version').textContent, 'v1.2.0');
    const feedback = new URL(env.document.querySelector('#feedback').href);
    assert.equal(feedback.protocol, 'mailto:');
    assert.equal(feedback.pathname, 'denis@malina.page');
    assert.match(feedback.searchParams.get('body'), /1\.2\.0/);
    assert.match(env.document.body.textContent, /IP/);
    assert.match(env.document.body.textContent, /cookies/);
    const consent = env.document.querySelector('[data-i18n=consent]');
    assert.match(consent.textContent, /IP/); assert.equal(consent.closest('details'), null);
    assert.equal(env.document.querySelector('[data-i18n=source]').closest('details'), null);
    assert.equal(env.document.querySelector('[data-i18n=policy]').href, 'https://malina.page/zorro/privacy.html');
    assert.equal(env.document.querySelector('a').rel, 'noopener noreferrer');
    assert.ok([...env.document.querySelectorAll('[data-i18n]')].every(n => n.textContent.length > 0));
  }
});
test('toggle commits via background and delivery updates do not trigger message loops', async t => {
  const env = setup(t, 'en', async m => ({ ok: true, estimates: true, enabled: m.type === 'ryd.configure' ? m.enabled : true, pending: 0 }));
  await flush(); const toggle = env.document.querySelector('#enabled');
  toggle.checked = false; toggle.dispatchEvent(new env.window.Event('change')); await flush();
  assert.equal(toggle.checked, false); assert.match(env.document.querySelector('#status').textContent, /off/);
  assert.equal(env.requests.filter(m => m.type !== 'ryd.activeStats').length, 2);
  env.change({ estimates: true, enabled: false, queue: {}, lastFailure: { videoId: 'YLUD8tKK5yM', at: 1, reason: 'expired' } });
  assert.match(env.document.querySelector('#failure').textContent, /24-hour/); assert.equal(env.requests.filter(m => m.type !== 'ryd.activeStats').length, 2);
});
test('failed initial settings read keeps the toggle disabled; failed save restores its value', async t => {
  const unavailable = setup(t, 'en', async () => ({ ok: false })); await flush();
  assert.equal(unavailable.document.querySelector('#enabled').disabled, true);
  const env = setup(t, 'en', async m => m.type === 'ryd.configure' ? { ok: false } : { ok: true, estimates: true, enabled: true, pending: 0 }); await flush();
  const toggle = env.document.querySelector('#enabled'); toggle.checked = false;
  toggle.dispatchEvent(new env.window.Event('change')); await flush();
  assert.equal(toggle.checked, true); assert.match(env.document.querySelector('#status').textContent, /could not be saved/);
});
test('compact popup shows only statistics, preserving zero; other pages show a short hint', async t => {
  const env = setup(t, 'en', async () => ({ ok: true, stats: { likes: 0, dislikes: 0 } }), 'popup.html');
  await flush();
  assert.equal(env.document.querySelector('#video-stats').hidden, false);
  assert.equal(env.document.querySelector('#video-likes').textContent, '0');
  assert.equal(env.document.querySelector('#video-dislikes').textContent, '≈ 0');
  assert.equal(env.document.querySelector('#enabled'), null);
  assert.equal(env.document.querySelector('header'), null);
  assert.equal(env.requests.length, 1);
  const empty = setup(t, 'ru', async () => ({ ok: false, error: 'no-video' }), 'popup.html');
  await flush();
  assert.equal(empty.document.querySelector('#video-stats').hidden, true);
  assert.match(empty.document.querySelector('#video-status').textContent, /Open a video|Откройте видео/);
});
test('settings and popup ask before any lookup, with two equal answers and a way back', async t => {
  for (const page of ['settings.html', 'popup.html']) for (const language of ['en', 'ru']) {
    let estimates = null;
    const env = setup(t, language, async m => {
      if (m.type === 'ryd.configure') estimates = m.estimates;
      if (m.type === 'ryd.activeStats') return estimates ? { ok: true, stats: { likes: 1, dislikes: 2 } } : { ok: false, error: 'consent', declined: estimates === false };
      return { ok: true, estimates, enabled: false, pending: 0 };
    }, page);
    await flush(); const $ = s => env.document.querySelector(s);
    const main = () => $(page === 'popup.html' ? '#video-stats' : '#options');
    assert.equal($('#permission').hidden, false); assert.equal(main().hidden, true);
    assert.match($('#permission').textContent, /IP/); assert.match($('#permission').textContent, /ID/);
    assert.equal($('#permission [data-i18n=policy]').href, 'https://malina.page/zorro/privacy.html');
    assert.equal($('#allow').className, $('#decline').className); assert.equal($('#permission-status').textContent, '');
    $('#decline').click(); await flush();
    assert.equal(estimates, false); assert.equal($('#permission').hidden, false); assert.equal(main().hidden, true);
    assert.notEqual($('#permission-status').textContent, '');
    $('#allow').click(); await flush(); await flush();
    assert.equal(estimates, true); assert.equal($('#permission').hidden, true); assert.equal(main().hidden, false);
    if (page === 'popup.html') continue;
    assert.equal($('#enabled').checked, false, 'votes stay off');
    $('#estimates').checked = false; $('#estimates').dispatchEvent(new env.window.Event('change')); await flush();
    assert.equal(estimates, false); assert.equal($('#permission').hidden, false);
  }
});
test('a failed first load is visible although the options are hidden', async t => {
  const env = setup(t, 'en', async () => ({ ok: false })); await flush();
  const status = env.document.querySelector('#status');
  assert.match(status.textContent, /could not be loaded/); assert.equal(status.closest('[hidden]'), null);
});
