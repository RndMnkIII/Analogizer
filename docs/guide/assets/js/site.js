/* Shared chrome (header, footer), data-driven tables and assistant boot. */
(function () {
  'use strict';
  const AZ = window.AZ, A = window.AzAssistant;
  const page = document.body.dataset.page || '';
  const tr = (o, l) => (o ? (o[l] || o.en || '') : '');
  const LANG = window.AZ_LANG === 'es' ? 'es' : 'en';           // set by i18n.js (saved choice or browser language)
  const T = (en, es) => (LANG === 'es' ? es : en);

  const NAV = [['index.html', T('HOME', 'INICIO'), 'home'], ['start.html', T('START', 'EMPEZAR'), 'start'], ['video.html', T('VIDEO', 'VÍDEO'), 'video'], ['snac.html', 'SNAC', 'snac'],
    ['cores.html', 'CORES', 'cores'], ['news.html', T('NEWS', 'NOVEDADES'), 'news'], ['setup.html', T('SETUP', 'AJUSTES'), 'setup'], ['hardware.html', 'HW', 'hw']];
  const REPO = 'https://github.com/RndMnkIII/Analogizer';

  function h(tag, attrs) {
    const e = document.createElement(tag);
    if (attrs) for (const k in attrs) { if (k === 'class') e.className = attrs[k]; else if (k === 'text') e.textContent = attrs[k]; else e.setAttribute(k, attrs[k]); }
    for (let i = 2; i < arguments.length; i++) [].concat(arguments[i]).forEach(c => { if (c != null && c !== false) e.append(c.nodeType ? c : document.createTextNode(String(c))); });
    return e;
  }

  /* ---------- header & footer ---------- */
  const header = document.getElementById('site-header');
  if (header) {
    const wrap = h('div', { class: 'wrap' },
      h('a', { class: 'brand', href: 'index.html' }, h('img', { src: 'assets/img/logo.svg', alt: '' }), h('span', { text: 'ANALOGIZER' })),
      h('nav', { class: 'tabs', 'aria-label': T('Main', 'Principal') }, NAV.map(n => h('a', { href: n[0], text: n[1], class: n[2] === page ? 'on' : '', 'aria-current': n[2] === page ? 'page' : null }))),
      h('div', { class: 'lang', role: 'group', 'aria-label': T('Language', 'Idioma') },
        ['en', 'es'].map(l => h('button', { type: 'button', class: l === LANG ? 'on' : '', lang: l, 'aria-pressed': l === LANG ? 'true' : 'false', text: l.toUpperCase(),
          title: l === 'en' ? 'English' : 'Español' }))));
    header.append(wrap);
    [].forEach.call(wrap.querySelectorAll('.lang button'), b => b.addEventListener('click', () => { if (b.lang !== LANG) window.AzI18n.setLang(b.lang); }));
  }
  const footer = document.getElementById('site-footer');
  if (footer) {
    footer.parentNode.insertBefore(h('div', { class: 'band' }, T('Ready? Press start → ', '¿Listo? Pulsa start → '), h('a', { href: 'start.html', text: T('build your kit', 'monta tu kit') })), footer);
    footer.append(h('div', { class: 'wrap' },
      h('div', null, h('b', { text: 'Analogizer-FPGA' }), h('br'), T('Analog video and native controllers for the Analogue Pocket.', 'Vídeo analógico y mandos nativos para la Analogue Pocket.')),
      h('ul', null,
        h('li', null, h('a', { href: 'https://www.analogizer-fpga.com', text: T('Store', 'Tienda') })),
        h('li', null, h('a', { href: REPO, text: 'GitHub' })),
        h('li', null, h('a', { href: REPO + '/wiki', text: T('Legacy wiki', 'Wiki antigua') })),
        h('li', null, h('a', { href: 'jr.html', text: T('Meet Jr.', 'Conoce a Jr.') })),
        h('li', null, h('a', { href: 'https://github.com/RndMnkIII/AnalogizerToolbox', text: 'Analogizer Toolbox' })),
        h('li', null, h('a', { href: 'https://github.com/RndMnkIII/AnalogizerConfigurator', text: 'Configurator' })))));
  }

  /* ---------- data-driven: video page ---------- */
  const ladderEl = document.getElementById('ladder');
  if (ladderEl) {
    const LADDER = ['scart', 'ypbpr', 'svideo', 'composite', 'vga'];
    const card = (id, n) => {
      const d = AZ.displays[id];
      const dl = h('dl', null,
        h('dt', { text: 'Cable' }), h('dd', { text: tr(d.cable, LANG) }),
        h('dt', { text: T('Menu', 'Menú') }), h('dd', { text: tr(d.setting, LANG) }));
      if (d.sog) dl.append(h('dt', { text: T('Switch', 'Interruptor') }), h('dd', { text: T('SOG → ON (Analogizer R2 or newer)', 'SOG → ON (Analogizer R2 o posterior)') }));
      if (d.power) dl.append(h('dt', { text: T('Power', 'Alimentación') }), h('dd', { text: T('Needs the 5 V USB-C supply.', 'Necesita la fuente USB-C de 5 V.') }));
      return h('div', { class: 'card mode' }, h('div', { class: 'rank', text: n ? '#' + n : '•' }),
        h('div', null, h('h3', { text: tr(d.label, LANG) }), d.sog ? h('span', { class: 'tag amber', text: 'SOG' }) : null, h('span', { class: 'tag', text: d.mode }), dl));
    };
    LADDER.forEach((id, i) => ladderEl.append(card(id, i + 1)));
    const other = document.getElementById('other-outputs');
    ['bnc', 'rgsb', 'jamma', 'hdmi'].forEach(id => other.append(card(id, 0)));
  }

  /* ---------- data-driven: SNAC table ---------- */
  const snacBody = document.getElementById('snac-body');
  if (snacBody) {
    Object.keys(AZ.controllers).forEach(id => {
      const c = AZ.controllers[id];
      if (c.gun) return; // light guns have their own section
      snacBody.append(h('tr', null, h('td', null, h('b', { text: tr(c.label, LANG) })), h('td', { text: c.snacType }), h('td', { text: c.players }),
        h('td', { text: tr(c.adapter, LANG) }), h('td', { text: tr(c.note, LANG) })));
    });
  }

  /* ---------- data-driven: cores table with filters ---------- */
  const coresBody = document.getElementById('cores-body');
  if (coresBody) {
    const SHORT = { snes: 'SNES', nes: 'NES', db15: 'DB15', pce: 'PCE', psx: 'PSX', n64: 'N64', genesis: 'GEN', ps2kb: 'PS/2', guncon: 'GunCon', zapper: 'Zapper', phaser: 'Phaser', justifier: 'Justifier' };
    const q = document.getElementById('f-q'), fs = document.getElementById('f-snac'), fc = document.getElementById('f-cfg'), count = document.getElementById('f-count');
    const so = document.getElementById('f-sort');
    [['', T('Default order', 'Orden original')], ['az', 'A–Z'], ['latest', T('Latest update', 'Última actualización')], ['first', T('Newest cores', 'Cores más nuevos')]]
      .forEach(o => so.append(h('option', { value: o[0], text: o[1] })));
    const az = (a, b) => a.n.localeCompare(b.n);
    const ORDER = { az: az, latest: (a, b) => b.latest.localeCompare(a.latest) || az(a, b), first: (a, b) => b.first.localeCompare(a.first) || az(a, b) };
    Object.keys(SHORT).forEach(k => fs.append(h('option', { value: k, text: SHORT[k] + ' — ' + tr(AZ.controllers[k].label, LANG) })));
    Object.keys(AZ.configLabel).forEach(k => fc.append(h('option', { value: k, text: tr(AZ.configLabel[k], LANG) })));
    function render() {
      const text = q.value.trim().toLowerCase();
      coresBody.textContent = '';
      let n = 0;
      (so.value ? AZ.cores.slice().sort(ORDER[so.value]) : AZ.cores).forEach(c => {
        if (text && (c.n + ' ' + tr(c.note, LANG)).toLowerCase().indexOf(text) < 0) return;
        if (fs.value && c.s.indexOf(fs.value) < 0) return;
        if (fc.value && c.c !== fc.value) return;
        n++;
        coresBody.append(h('tr', null, h('td', null, c.u ? h('a', { href: c.u, rel: 'noopener' }, h('b', { text: c.n })) : h('b', { text: c.n })), h('td', { class: 'mono', text: c.v }), h('td', { class: 'mono', text: c.latest || '—' }),
          h('td', { text: tr(AZ.configLabel[c.c], LANG) }),
          h('td', null, c.s.map(s => h('span', { class: 'tag' + (s === fs.value ? ' amber' : ''), text: SHORT[s] || s }))), h('td', { text: tr(c.o, LANG) || '—' }), h('td', { text: tr(c.note, LANG) })));
      });
      count.textContent = n + ' / ' + AZ.cores.length + ' cores';
    }
    [q, fs, fc, so].forEach(el => el.addEventListener('input', render));
    render();
  }

  /* ---------- data-driven: light guns ---------- */
  const gunsBody = document.getElementById('guns-body');
  if (gunsBody) {
    AZ.guns.forEach(g => gunsBody.append(h('tr', null,
      h('td', null, h('b', { text: tr(g.label, LANG) })), h('td', { text: g.system }),
      h('td', null, h('a', { href: g.url, rel: 'noopener', text: g.core })), h('td', { text: tr(g.how, LANG) }))));
  }

  /* ---------- data-driven: news & press ---------- */
  const MONTHS = LANG === 'es' ? ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'] : ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  function fmtDate(d) {
    const p = (d || '').split('-');
    if (p.length === 3) return +p[2] + ' ' + MONTHS[+p[1] - 1] + ' ' + p[0];
    if (p.length === 2) return MONTHS[+p[1] - 1] + ' ' + p[0];
    return '';
  }
  const KIND = { news: [T('NEWS', 'NOTICIA'), 'blue'], press: [T('PRESS', 'PRENSA'), 'blue'], core: ['CORE', 'amber'], tool: [T('TOOL', 'HERRAMIENTA'), ''] };
  // one line icon per kind (24x24, drawn with the text colour of its tag)
  const ICON = {
    news: 'M3 10v4h4l9 5V5l-9 5zM19 9a4 4 0 0 1 0 6M7 14l1.5 6h3L10 14',
    press: 'M4 5h13v14H6a2 2 0 0 1-2-2zM17 9h3v8a2 2 0 0 1-3 2M7 8h7v3H7zM7 14h7M7 16.5h7',
    core: 'M7 7h10v10H7zM10 10h4v4h-4zM9 3v4M15 3v4M9 17v4M15 17v4M3 9h4M3 15h4M17 9h4M17 15h4',
    tool: 'M14.5 6.5a4 4 0 0 1 5-4l-2.500 2.500 2 2 2.500-2.500a4 4 0 0 1-5 5L8 18a2 2 0 0 1-3-3l8.500-8.500z'
  };
  function icon(kind) {
    const NS = 'http://www.w3.org/2000/svg', svg = document.createElementNS(NS, 'svg'), path = document.createElementNS(NS, 'path');
    const a = { viewBox: '0 0 24 24', width: '18', height: '18', fill: 'none', stroke: 'currentColor', 'stroke-width': '1.8', 'stroke-linecap': 'round', 'stroke-linejoin': 'round', 'aria-hidden': 'true', focusable: 'false' };
    for (const k in a) svg.setAttribute(k, a[k]);
    path.setAttribute('d', ICON[kind] || ICON.news);
    svg.append(path);
    return svg;
  }
  // social network of an entry: by the link, or by the source ("r/..." is Reddit)
  // Icons: assets/img/social (Simple Icons, CC0); the marks belong to their owners.
  const SOCIAL = { reddit: ['Reddit', ['reddit.com', 'redd.it']], x: ['X', ['x.com', 'twitter.com']], youtube: ['YouTube', ['youtube.com', 'youtu.be']] };
  function social(n) {
    let host = '';
    try { host = new URL(n.url).hostname; } catch (e) { /* no link */ }
    const src = (n.src || '').trim().toLowerCase();
    const id = Object.keys(SOCIAL).find(k => SOCIAL[k][1].some(d => host === d || host.endsWith('.' + d)))
      || (src.startsWith('r/') ? 'reddit' : Object.keys(SOCIAL).find(k => src === k));
    return id ? h('span', { class: 'social ' + id, role: 'img', 'aria-label': SOCIAL[id][0], title: SOCIAL[id][0] }) : null;
  }
  function newsCard(n) {
    const k = KIND[n.kind] || ['', ''];
    return h('a', { class: 'card news', href: n.url, rel: 'noopener' },
      h('div', { class: 'meta' }, h('span', { class: 'tag kind ' + k[1] }, icon(n.kind), k[0]), social(n), h('span', { class: 'muted mono', text: [fmtDate(n.date), n.src].filter(Boolean).join(' · ') })),
      h('h3', { text: typeof n.title === 'string' ? n.title : tr(n.title, LANG) }), h('p', { text: tr(n.sum, LANG) }));
  }
  const byDate = (a, b) => (b.date || '0').localeCompare(a.date || '0');
  const latestEl = document.getElementById('latest');
  if (latestEl) AZ.news.slice().sort(byDate).slice(0, 3).forEach(n => latestEl.append(newsCard(n)));
  const pressEl = document.getElementById('press-list');
  if (pressEl) {
    // news & articles: newest first, with a search box over title, summary, source and date
    const fold = t => t.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
    const items = AZ.news.filter(n => n.kind === 'press' || n.kind === 'news').sort(byDate).map(n => ({
      n: n, text: fold([typeof n.title === 'string' ? n.title : tr(n.title, LANG), tr(n.sum, LANG), n.src, n.date, fmtDate(n.date)].join(' ')) }));
    const q = document.getElementById('f-news'), count = document.getElementById('f-news-count'), none = document.getElementById('f-news-none');
    q.placeholder = T('Search news and articles…', 'Buscar noticias y artículos…');
    q.setAttribute('aria-label', q.placeholder);
    none.textContent = T('Nothing matches that search.', 'No hay resultados para esa búsqueda.');
    const render = () => {
      const words = fold(q.value).split(/\s+/).filter(Boolean);
      const found = items.filter(i => words.every(w => i.text.indexOf(w) >= 0));
      pressEl.textContent = '';
      found.forEach(i => pressEl.append(newsCard(i.n)));
      count.textContent = found.length + ' / ' + items.length;
      none.hidden = found.length > 0;
    };
    q.addEventListener('input', render);
    render();
  }
  const coreNewsEl = document.getElementById('core-news');
  if (coreNewsEl) AZ.news.filter(n => n.kind === 'core' || n.kind === 'tool').sort(byDate).forEach(n => coreNewsEl.append(newsCard(n)));

  /* ---------- start page: assistant embed + kit builder ---------- */
  const embedEl = document.getElementById('ana-embed');
  if (embedEl) A.mount({ container: embedEl });
  const bDisp = document.getElementById('b-display');
  if (bDisp) {
    const bCtrl = document.getElementById('b-ctrl'), bReg = document.getElementById('b-region'), bRev = document.getElementById('b-rev'), out = document.getElementById('builder-out');
    Object.keys(AZ.displays).forEach(id => bDisp.append(h('option', { value: id, text: tr(AZ.displays[id].label, LANG) })));
    Object.keys(AZ.controllers).forEach(id => bCtrl.append(h('option', { value: id, text: tr(AZ.controllers[id].label, LANG) })));
    document.getElementById('b-go').addEventListener('click', () => {
      const st = { display: bDisp.value || null, ctrl: bCtrl.value ? [bCtrl.value] : ['none'], region: bReg.value || null, rev: bRev.value ? +bRev.value : null };
      out.textContent = '';
      out.append(h('div', { class: 'card' }, A.kitNode(st, LANG)));
    });
  }

  /* ---------- photo carousels: arrows, keys and the n / N counter (swiping works by itself) ---------- */
  document.querySelectorAll('[data-carousel]').forEach(c => {
    const strip = c.querySelector('.strip'), slides = [].slice.call(strip.children), count = c.querySelector('.car-count');
    const prev = c.querySelector('[data-car="-1"]'), next = c.querySelector('[data-car="1"]');
    const step = () => (slides.length > 1 ? slides[1].offsetLeft - slides[0].offsetLeft : strip.clientWidth) || 1;
    const index = () => Math.max(0, Math.min(slides.length - 1, Math.round(strip.scrollLeft / step())));
    const go = i => strip.scrollTo({ left: Math.max(0, Math.min(slides.length - 1, i)) * step(), behavior: 'smooth' });
    let raf = 0;
    const sync = () => {
      raf = 0;
      const i = index();
      if (count && slides.length > 1) count.textContent = (i + 1) + ' / ' + slides.length;
      prev.setAttribute('aria-disabled', i === 0);
      next.setAttribute('aria-disabled', i === slides.length - 1);
    };
    strip.addEventListener('scroll', () => { if (!raf) raf = requestAnimationFrame(sync); }, { passive: true });
    prev.addEventListener('click', () => go(index() - 1));
    next.addEventListener('click', () => go(index() + 1));
    strip.addEventListener('keydown', e => {
      if (e.key === 'ArrowLeft') { e.preventDefault(); go(index() - 1); }
      else if (e.key === 'ArrowRight') { e.preventDefault(); go(index() + 1); }
    });
    window.addEventListener('resize', sync);
    sync();
  });

  /* ---------- floating assistant everywhere except the start page ---------- */
  if (!embedEl) A.mount({});
})();
