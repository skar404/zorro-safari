(() => {
  'use strict';
  const ru = (browser.i18n.getUILanguage() || navigator.language).startsWith('ru');
  document.documentElement.lang = ru ? 'ru' : 'en';
  const text = ru ? {
    feedback: 'Отправить отзыв',
    likes: 'Лайки', dislikes: 'Дизлайки', refresh: 'Обновить', statsLoading: 'Загружаем статистику…',
    noVideo: 'Откройте видео на поддерживаемом сайте в этой вкладке.', statsError: 'Не удалось загрузить статистику. Проверьте доступ расширения к сайтам в настройках Safari.', changed: 'Видео изменилось. Нажмите «Обновить».',
    intro: '≈ — оценка независимого открытого сервиса.',
    toggle: 'Отправлять мои голоса сервису оценок',
    askTitle: 'Показывать оценку дизлайков?',
    askWhat: 'Чтобы показать число, Zorro отправляет ID каждого видео, которое вы открываете, независимому сервису оценок. Это не наш сервис. Он также видит ваш IP-адрес.',
    askNothing: 'Пока вы не разрешите, ничего не отправляется. Выбор можно изменить в настройках расширения.',
    allow: 'Разрешить', decline: 'Не разрешать',
    declined: 'Оценка выключена, расширение ничего не отправляет. Разрешить её можно здесь в любой момент.',
    estimatesToggle: 'Показывать оценку дизлайков',
    estimatesNote: 'ID открытых видео уходят независимому сервису оценок, он видит ваш IP-адрес. Выключение останавливает все запросы расширения. У окна «Поделиться» своё разрешение, оно отзывается там же.',
    consent: 'Отправка выключена, пока вы её не включите. После включения каждый ваш лайк, дизлайк или отмена уходит независимому сервису оценок вместе с ID видео и случайным ID установки. Сервис видит ваш IP-адрес.',
    offNote: 'Выключение удаляет очередь. Уже принятые сервером голоса остаются. Статистика продолжает загружаться.',
    privacyTitle: 'Голоса и приватность',
    privacyStats: 'Для статистики сервис получает ID открытого видео.',
    privacyVotes: 'При отправке голоса: случайный ID установки, ID видео, лайк, дизлайк или отмена и данные проверки challenge. Имя и аккаунт на сайте с видео не передаются.',
    privacyNetwork: 'Запросы отправляются без cookies и referrer. Сервер также видит ваш IP-адрес. ID, настройка и очередь хранятся локально; очередь — не более 24 часов.',
    source: 'Источник данных ↗', policy: 'Политика приватности ↗',
    off: 'Отправка выключена.', ready: 'Отправка включена.', pending: 'Ожидают доставки: ',
    delivered: 'Последний голос доставлен', failed: 'Последний голос не доставлен',
    earlier: 'Есть недоставленный голос', expired: 'истёк срок ожидания 24 часа',
    limit: 'очередь заполнена', network: 'не удалось получить подтверждение сервиса',
    unavailable: 'Не удалось прочитать настройки. Откройте popup ещё раз.',
    saveError: 'Не удалось сохранить настройку. Попробуйте ещё раз.',
  } : {
    feedback: 'Send feedback',
    likes: 'Likes', dislikes: 'Dislikes', refresh: 'Refresh', statsLoading: 'Loading statistics…',
    noVideo: 'Open a video on a supported site in this tab.', statsError: 'Statistics could not be loaded. Check the extension’s website access in Safari settings.', changed: 'The video changed. Click Refresh.',
    intro: '≈ is an estimate from an independent open service.',
    toggle: 'Send my votes to the estimate service',
    askTitle: 'Show dislike estimates?',
    askWhat: 'To show a number, Zorro sends the ID of each video you open to an independent estimate service. It is not our service. It also sees your IP address.',
    askNothing: 'Nothing is sent until you allow it. You can change your choice in the extension settings.',
    allow: 'Allow', decline: 'Don’t allow',
    declined: 'Estimates are off and the extension sends nothing. You can allow them here at any time.',
    estimatesToggle: 'Show dislike estimates',
    estimatesNote: 'IDs of the videos you open go to the independent estimate service, which sees your IP address. Turning this off stops all requests from this extension. The share sheet has its own permission, which you withdraw there.',
    consent: 'Off until you turn it on. When on, each like, dislike or withdrawal you make goes to the independent estimate service with the video ID and a random installation ID. The service sees your IP address.',
    offNote: 'Turning this off clears the queue. Votes already accepted by the server remain. Statistics still load.',
    privacyTitle: 'Votes & privacy',
    privacyStats: 'For statistics, the service receives the ID of the video you open.',
    privacyVotes: 'Voting sends a random installation ID, video ID, like, dislike or withdrawal, and challenge data. Your name and video site account are not sent.',
    privacyNetwork: 'Requests omit cookies and referrer. The server also sees your IP address. The ID, preference and queue stay in local storage; queued votes expire after 24 hours.',
    source: 'Data source ↗', policy: 'Privacy policy ↗',
    off: 'Vote submission is off.', ready: 'Vote submission is on.', pending: 'Awaiting delivery: ',
    delivered: 'Last vote delivered', failed: 'Last vote was not delivered',
    earlier: 'A vote was not delivered', expired: 'the 24-hour waiting period expired',
    limit: 'the queue is full', network: 'The service’s confirmation could not be obtained',
    unavailable: 'Settings could not be loaded. Reopen this popup.',
    saveError: 'The setting could not be saved. Please try again.',
  };
  const send = message => browser.runtime.sendMessage({ version: 1, ...message });
  for (const node of document.querySelectorAll('[data-i18n]')) node.textContent = text[node.dataset.i18n];
  const permission = document.getElementById('permission');
  const permissionStatus = document.getElementById('permission-status');
  function askPermission(declined) {
    permission.hidden = false;
    permissionStatus.textContent = declined ? text.declined : '';
  }
  // Both answers are saved the same way; onSaved receives the background's new state.
  function onAnswer(onSaved) {
    for (const [id, estimates] of [['allow', true], ['decline', false]]) {
      document.getElementById(id).addEventListener('click', async () => {
        try {
          const result = await send({ type: 'ryd.configure', estimates });
          if (!result?.ok) throw new Error('save');
          onSaved(result);
        } catch { permissionStatus.textContent = text.saveError; }
      });
    }
  }
  if (document.body.classList.contains('compact')) {
    document.getElementById('likes-label').textContent = text.likes;
    document.getElementById('dislikes-label').textContent = text.dislikes;
    const status = document.getElementById('video-status');
    const load = () => {
    permission.hidden = true;
    status.hidden = false;
    status.textContent = ru ? 'Загрузка…' : 'Loading…';
    send({ type: 'ryd.activeStats' }).then(result => {
      if (result?.error === 'consent') {
        status.hidden = true;
        askPermission(result.declined);
        return;
      }
      if (!result?.ok) {
        status.textContent = result?.error === 'no-video' ? text.noVideo :
          ru ? 'Не удалось загрузить. Откройте окно ещё раз.' : 'Could not load. Reopen this popup.';
        return;
      }
      if (![result.stats?.likes, result.stats?.dislikes].every(n => Number.isSafeInteger(n) && n >= 0)) throw new Error('stats');
      const format = new Intl.NumberFormat(ru ? 'ru' : 'en');
      document.getElementById('video-likes').textContent = format.format(result.stats.likes);
      document.getElementById('video-dislikes').textContent = '≈ ' + format.format(result.stats.dislikes);
      document.getElementById('video-dislikes').title = text.intro;
      status.hidden = true;
      document.getElementById('video-stats').hidden = false;
    }).catch(() => { status.textContent = ru ? 'Не удалось загрузить. Откройте окно ещё раз.' : 'Could not load. Reopen this popup.'; });
    };
    onAnswer(result => { if (result.estimates) load(); else askPermission(true); });
    load();
    return;
  }
  const version = browser.runtime.getManifest().version;
  document.getElementById('version').textContent = `v${version}`;
  document.getElementById('feedback').href = 'mailto:denis@malina.page?subject=' +
    encodeURIComponent('Zorro — ' + text.feedback) + '&body=' +
    encodeURIComponent(`\n\nZorro v${version} · Safari extension`);
  const toggle = document.getElementById('enabled');
  const estimates = document.getElementById('estimates');
  const options = document.getElementById('options');
  const status = document.getElementById('status');
  const failure = document.getElementById('failure');
  let saving = false;
  const stamp = record => record ? ` · ${new Date(record.at).toLocaleTimeString(ru ? 'ru' : 'en', { hour: '2-digit', minute: '2-digit' })}` : '';
  function render(result) {
    options.hidden = result.estimates !== true;
    if (options.hidden) askPermission(result.estimates === false); else permission.hidden = true;
    estimates.checked = result.estimates === true;
    estimates.disabled = saving;
    toggle.checked = result.enabled;
    toggle.disabled = saving;
    status.textContent = options.hidden ? '' : !result.enabled ? text.off : result.pending ? text.pending + result.pending :
      result.lastDelivery?.status === 'delivered' ? text.delivered + stamp(result.lastDelivery) :
      result.lastDelivery?.status === 'failed' ? text.failed + stamp(result.lastDelivery) : text.ready;
    const failed = result.lastFailure;
    failure.hidden = !failed;
    failure.textContent = failed ? `${text.earlier}: ${failed.reason === 'expired' ? text.expired :
      failed.reason === 'queue-full' ? text.limit : text.network}${stamp(failed)}.` : '';
  }
  onAnswer(render);
  for (const [input, key] of [[estimates, 'estimates'], [toggle, 'enabled']]) input.addEventListener('change', async () => {
    const value = input.checked;
    saving = true;
    input.disabled = true;
    try {
      const result = await send({ type: 'ryd.configure', [key]: value });
      if (!result?.ok) throw new Error('save');
      saving = false;
      render(result);
    } catch {
      input.checked = !value;
      status.textContent = text.saveError;
    } finally { saving = false; input.disabled = false; }
  });
  browser.storage.onChanged.addListener((changes, area) => {
    const state = changes.rydState?.newValue;
    if (area === 'local' && state) render({ ...state, pending: Object.keys(state.queue || {}).length });
  });
  send({ type: 'ryd.status' }).then(result => {
    if (!result?.ok) throw new Error('load');
    render(result);
  }).catch(() => { status.textContent = text.unavailable; });
})();
