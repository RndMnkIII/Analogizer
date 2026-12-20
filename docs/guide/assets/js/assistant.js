/* ------------------------------------------------------------------
   Analogizer Jr. — the Analogizer guide.
   100 % client side: no server, no API key, no data leaves the browser.
   He understands free text in English and Spanish, extracts what the
   user owns (display, controller, region, revision) and builds a kit
   from the knowledge base (kb.js). Anything outside the knowledge base
   gets an honest "I don't know" instead of a guess. Every kind of answer
   comes with its own pose of the pixel-art mascot (jr.js).
   ------------------------------------------------------------------ */
(function () {
  'use strict';
  const AZ = window.AZ;
  const PAGE_LANG = window.AZ_LANG === 'es' ? 'es' : (window.AZ_LANG === 'en' ? 'en' : ((navigator.language || 'en').toLowerCase().indexOf('es') === 0 ? 'es' : 'en')); // site language (i18n.js)
  const REDUCED = !!(window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches);
  const tr = (o, l) => (o ? (o[l] || o.en || '') : '');
  const L = (l, en, es) => (l === 'es' ? es : en);

  /* ---------------- tiny DOM helper ---------------- */
  function h(tag, attrs) {
    const e = document.createElement(tag);
    if (attrs) for (const k in attrs) {
      if (k === 'class') e.className = attrs[k];
      else if (k === 'text') e.textContent = attrs[k];
      else if (k.indexOf('on') === 0) e.addEventListener(k.slice(2), attrs[k]);
      else e.setAttribute(k, attrs[k]);
    }
    for (let i = 2; i < arguments.length; i++) {
      [].concat(arguments[i]).forEach(c => { if (c == null || c === false) return; e.append(c.nodeType ? c : document.createTextNode(String(c))); });
    }
    return e;
  }
  const tag = (text, kind) => h('span', { class: 'tag ' + (kind || ''), text });
  const link = (href, text) => h('a', { href, text });

  /* ---------------- text understanding ---------------- */
  const norm = s => s.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '')
    .replace(/[^a-z0-9\/+\-.]+/g, ' ').replace(/\s+/g, ' ').trim();
  const reCache = {};
  function has(t, term) {
    let re = reCache[term];
    if (!re) re = reCache[term] = new RegExp('(^|[^a-z0-9])' + term.replace(/[.*+?^${}()|[\]\\\/]/g, '\\$&') + '([^a-z0-9]|$)');
    return re.test(t);
  }

  const DISPLAY = [
    { id: 'ypbpr', k: ['ypbpr', 'y pb pr', 'component', 'components', 'componente', 'componentes', 'yuv'] },
    { id: 'rgsb', k: ['rgsb', 'sync on green', 'sog', 'sincronismo en verde'] },
    { id: 'scart', k: ['scart', 'euroconector', 'peritel', 'rgbs', 'rgb scart'] },
    { id: 'bnc', k: ['bnc', 'pvm', 'bvm', 'monitor profesional', 'professional monitor'] },
    { id: 'svideo', k: ['s-video', 'svideo', 's video', 'y/c', 'yc'] },
    { id: 'composite', k: ['composite', 'compuesto', 'cvbs', 'video compuesto', 'rca amarillo', 'yellow rca'] },
    { id: 'vga', k: ['vga', 'rgbhv', 'scandoubler', 'monitor de pc', 'pc monitor'] },
    { id: 'jamma', k: ['jamma', 'arcade monitor', 'monitor de arcade', 'monitor arcade', 'recreativa'] },
    { id: 'hdmi', k: ['hdmi', 'led tv', 'tv led', 'lcd', 'oled', 'plasma', 'smart tv', 'tv moderna', 'modern tv', 'flat screen', 'pantalla plana'] }
  ];
  const CONTROLLER = [
    { id: 'snes', k: ['snes', 'super nintendo', 'super nes', 'super famicom', 'sfc'] },
    { id: 'nes', k: ['nes', 'famicom', 'nintendo 8 bit', 'nintendo 8 bits'] },
    { id: 'db15', k: ['db15', 'db 15', 'db-15', 'neo geo', 'neogeo', 'arcade stick', 'joystick arcade', 'fightstick'] },
    { id: 'pce', k: ['pc engine', 'pcengine', 'turbografx', 'turbo grafx', 'tg16', 'tg-16', 'pce'] },
    { id: 'psx', k: ['psx', 'ps1', 'playstation', 'dualshock', 'dual shock', 'ds2', 'ps one'] },
    { id: 'n64', k: ['n64', 'nintendo 64'] },
    { id: 'genesis', k: ['genesis', 'mega drive', 'megadrive', 'mega-drive'] },
    { id: 'ps2kb', k: ['teclado', 'keyboard', 'raton', 'mouse', 'ps/2'] },
    { id: 'guncon', k: ['guncon', 'gun con', 'guncon45', 'gcon45', 'g-con45', 'g-con 45', 'namco gun'] },
    { id: 'zapper', k: ['zapper', 'nes zapper'] },
    { id: 'phaser', k: ['light phaser', 'phaser'] },
    { id: 'justifier', k: ['justifier'] }
  ];
  const NONE = ['no controller', 'no pad', 'sin mando', 'sin mandos', 'ninguno', 'solo la pocket', 'pocket buttons', 'botones de la pocket'];
  const REGION = [
    { id: 'ntsc', k: ['americano', 'americana', 'usa', 'eeuu', 'ee uu', 'estados unidos', 'united states', 'american', 'north america', 'norteamerica', 'ntsc', 'canada', 'japan', 'japon'] },
    { id: 'pal', k: ['europeo', 'europea', 'europe', 'european', 'pal', 'espana', 'spain', 'uk', 'reino unido', 'alemania', 'germany', 'francia', 'france'] }
  ];
  const INTENT = ['need', 'needs', 'necesito', 'necesita', 'necesitas', 'hace falta', 'falta', 'tengo', 'tienes', 'have', 'got', 'own', 'use', 'usar', 'usarlos', 'usarlo',
    'conectar', 'connect', 'cable', 'cables', 'comprar', 'buy', 'kit', 'setup', 'jugar', 'play', 'compatible', 'funciona', 'work', 'works', 'works with'];
  const CORESW = ['core', 'cores', 'juego', 'juegos', 'game', 'games'];
  const RESET = ['reset', 'start over', 'empezar de nuevo', 'reiniciar', 'borrar todo', 'clear'];
  const GREET = /^(hola|hello|hi|hey|buenas|buenos dias|buenas tardes|good morning)\b/;
  const THANKS = /^(thanks|thank you|thx|ty|gracias|muchas gracias|mil gracias|genial gracias|perfecto gracias|great thanks)\b/;
  const GUNS = ['guncon', 'zapper', 'phaser', 'justifier'];
  /* which pose of the mascot goes with each documented answer */
  const FAQ_MOOD = { what: 'explain', sog: 'explain', rev: 'idea', power: 'idea', audio: 'explain', scart: 'crt', yc: 'crt', quality: 'crt', pocketoff: 'idea', snac: 'pad', config: 'explain', toolbox: 'point', hdmi: 'crt', case: 'explain', buy: 'happy', usbpad: 'sorry', snacusb: 'sorry', snackinds: 'pad', vga: 'crt', lightguns: 'aim', guncon: 'aim', lag: 'idea', news: 'point' };
  const ES_W = ['que', 'tengo', 'mando', 'mandos', 'necesito', 'necesita', 'para', 'con', 'una', 'mi', 'mis', 'como', 'los', 'las', 'quiero', 'puedo', 'funciona', 'conectar', 'usar',
    'tele', 'televisor', 'cual', 'cuales', 'donde', 'hay', 'tambien', 'americana', 'americano', 'hola', 'gracias', 'sirve', 'pantalla', 'tiene', 'tienes', 'es', 'el', 'la', 'del', 'por', 'sin', 'se', 'soportan'];
  const EN_W = ['the', 'what', 'do', 'does', 'have', 'need', 'my', 'with', 'and', 'to', 'how', 'can', 'which', 'is', 'for', 'use', 'of', 'work', 'works', 'i', 'it', 'are', 'on', 'or', 'you', 'me', 'your', 'support', 'hello'];

  function detectLang(raw, t) {
    const toks = t.split(' ');
    let es = /[¿¡ñáéíóú]/i.test(raw) ? 1 : 0, en = 0;
    toks.forEach(w => { if (ES_W.indexOf(w) >= 0) es++; if (EN_W.indexOf(w) >= 0) en++; });
    if (es > en) return 'es';
    if (en > es) return 'en';
    return S.lang || PAGE_LANG;
  }

  function parse(t) {
    const hits = DISPLAY.filter(d => d.k.some(k => has(t, k))).map(d => d.id);
    hits.sort((a, b) => AZ.displays[a].rank - AZ.displays[b].rank);
    const ctrl = CONTROLLER.filter(c => c.k.some(k => has(t, k))).map(c => c.id);
    const none = NONE.some(k => has(t, k));
    const reg = REGION.find(r => r.k.some(k => has(t, k)));
    const m = t.match(/(^|[^a-z0-9])r([123])([^a-z0-9]|$)/);
    return { display: hits[0] || null, ctrl: ctrl.length ? ctrl : (none ? ['none'] : []), region: reg ? reg.id : null, rev: m ? +m[2] : null };
  }

  function faqMatch(t) {
    let best = null, bestScore = 0;
    AZ.faq.forEach(f => {
      let s = 0;
      f.k.forEach(k => { if (has(t, k)) s += k.indexOf(' ') >= 0 ? 3 : 2; });
      if (s > bestScore) { best = f; bestScore = s; }
    });
    return bestScore >= 2 ? best : null;
  }

  /* ---------------- conversation state ---------------- */
  const S = { lang: null, display: null, ctrl: [], region: null, rev: null };
  const resetState = () => { S.display = null; S.ctrl = []; S.region = null; S.rev = null; };
  function merge(e) {
    if (e.display) S.display = e.display;
    if (e.ctrl.length) S.ctrl = e.ctrl;
    if (e.region) S.region = e.region;
    if (e.rev) S.rev = e.rev;
  }

  /* mainstream systems first when we show only a few examples; the rest keep the wiki order */
  const FEATURED = ['SNES', 'NES', 'Genesis', 'PC Engine', 'Neo Geo', 'PlayStation', 'SMS', 'Amiga'];
  function coresFor(ids) {
    const rank = c => { const i = FEATURED.indexOf(c.n); return i < 0 ? 99 : i; };
    return AZ.cores.map((c, i) => ({ c, i })).filter(x => ids.every(id => x.c.s.indexOf(id) >= 0))
      .sort((a, b) => rank(a.c) - rank(b.c) || a.i - b.i).map(x => x.c);
  }

  /* ---------------- the kit ---------------- */
  function kitNode(st, lang) {
    const d = st.display ? AZ.displays[st.display] : null;
    const cids = st.ctrl.filter(c => c !== 'none');
    const cs = cids.map(id => AZ.controllers[id]);
    const li = (cls, ...kids) => h('li', cls ? { class: cls } : null, ...kids);
    const b = text => h('b', { text });

    const root = h('div', { class: 'kit' });
    root.append(h('h4', { text: L(lang, 'Your Analogizer kit', 'Tu kit para Analogizer') }));
    const sum = h('div', { class: 'sum' });
    if (d) sum.append(tag(tr(d.label, lang), 'blue'));
    cs.forEach(c => sum.append(tag(tr(c.label, lang), 'amber')));
    if (st.ctrl.indexOf('none') >= 0) sum.append(tag(L(lang, 'No SNAC controller', 'Sin mando SNAC'), 'amber'));
    if (st.region) sum.append(tag(st.region === 'ntsc' ? 'NTSC' : 'PAL'));
    root.append(sum);

    /* what you need */
    root.append(h('h5', { text: L(lang, 'What you need', 'Qué necesitas') }));
    const hw = h('ul');
    hw.append(li('', b('Analogizer'), d && d.sog
      ? L(lang, ' R2 or newer — it has the SOG switch, which must be ON for this output.', ' R2 o posterior: tiene el interruptor SOG, que debe estar en ON para esta salida.')
      : L(lang, ' in the Pocket’s cartridge slot.', ' en el puerto de cartucho de la Pocket.')));
    const why = [];
    if (cs.length) why.push(L(lang, 'native controllers', 'los mandos nativos'));
    if (st.display === 'scart') why.push(L(lang, 'RGB on SCART', 'RGB por SCART'));
    if (st.display === 'svideo' || st.display === 'composite') why.push(L(lang, 'the active Y/C adapter', 'el adaptador Y/C activo'));
    hw.append(li('', b(L(lang, '5 V USB-C power', 'Alimentación USB-C de 5 V')),
      L(lang, ' on the side connector — any phone charger, or the Pocket’s own.', ' en el conector lateral: vale un cargador de móvil o el de la Pocket.') +
      (why.length ? L(lang, ' Needed for ', ' Necesaria para ') + why.join(' + ') + '.' : '')));
    if (d) hw.append(li('', b(L(lang, 'Video cable', 'Cable de vídeo')), ' — ' + tr(d.cable, lang)));
    else hw.append(li('unv', b(L(lang, 'Video cable', 'Cable de vídeo')), ' — ' + L(lang, 'depends on the input your display has; tell me which one.', 'depende de la entrada de tu pantalla; dime cuál tiene.')));
    cs.forEach(c => hw.append(li('', b(tr(c.label, lang)), ' — ' + tr(c.adapter, lang))));
    if (cs.length && cids.some(id => ['snes', 'nes', 'db15', 'psx', 'pce', 'n64', 'guncon', 'zapper'].indexOf(id) >= 0)) hw.append(li('', b(L(lang, 'USB 3 cable', 'Cable USB 3')), ' — ' + tr(AZ.USB3_RULE, lang).replace(/^[^:]+:\s*/, '')));
    if (!cs.length && st.ctrl.indexOf('none') < 0) hw.append(li('unv', b(L(lang, 'Controller adapter', 'Adaptador de mando')), ' — ' + L(lang, 'tell me which controller you want to use, or “none”.', 'dime qué mando quieres usar, o “ninguno”.')));
    if (st.ctrl.indexOf('none') >= 0) hw.append(li('', b(L(lang, 'Controls', 'Controles')), ' — ' + L(lang, 'without SNAC you play with the Pocket’s own buttons.', 'sin SNAC juegas con los botones de la propia Pocket.')));
    hw.append(li('', b(L(lang, 'Audio cable', 'Cable de audio')), ' — ' + L(lang, 'from the Pocket’s 3.5 mm headphone jack to the TV’s audio input (RCA L/R on most TVs). Some VGA → SCART cables already include the jack.', 'del jack de auriculares de 3,5 mm de la Pocket a la entrada de audio de la TV (RCA L/R en la mayoría). Algunos cables VGA → SCART ya incluyen el jack.')));
    root.append(hw);

    /* how to set it up */
    root.append(h('h5', { text: L(lang, 'How to set it up', 'Cómo configurarlo') }));
    const set = h('ul');
    if (d) set.append(li('', b(L(lang, 'Video', 'Vídeo')), ' — ' + tr(d.setting, lang) + (d.sog ? L(lang, ', and flip the SOG switch to ON.', ', y pon el interruptor SOG en ON.') : '.')));
    if (cs.length) {
      set.append(li('', b('SNAC'), ' — ' + cs.map(c => c.snacType).join(' + ') + L(lang, '; keep the SNAC A/B switch on A.', '; deja el interruptor SNAC A/B en A.')));
      const list = coresFor(cids);
      if (list.length) {
        const names = list.slice(0, 6).map(c => c.n).join(', ');
        set.append(li('', b(L(lang, 'Core', 'Core')), ' — ' + L(lang, 'pick one that supports it, e.g. ', 'elige uno que lo soporte, p. ej. ') + names +
          (list.length > 6 ? L(lang, ' (+' + (list.length - 6) + ' more).', ' (+' + (list.length - 6) + ' más).') : '.')));
      } else {
        set.append(li('warn', b(L(lang, 'Core', 'Core')), ' — ' + L(lang, 'no single core in the list supports all of these at once.', 'ningún core de la lista soporta todos a la vez.')));
      }
    }
    set.append(li('', b(L(lang, 'Where settings live', 'Dónde se guardan los ajustes')), ' — ' + L(lang,
      'in the core’s Pocket menu, or in analogizer.bin / crtcfg.bin (best made with the Analogizer Toolbox core; Pupdate and AnalogizerConfigurator also make them), depending on the core.',
      'en el menú del core en la Pocket, o en analogizer.bin / crtcfg.bin (lo mejor es crearlos con el core Analogizer Toolbox; Pupdate y AnalogizerConfigurator también los crean), según el core.')));
    root.append(set);

    /* heads-up */
    const heads = [];
    if (st.rev === 1 && d && d.sog) heads.push(['warn', L(lang, 'The original Analogizer has no SOG switch: YPbPr and RGsB need R2 or newer.', 'El Analogizer original no tiene interruptor SOG: YPbPr y RGsB requieren R2 o posterior.')]);
    if (st.display === 'ypbpr' && st.region) heads.push(['', L(lang, 'Your region does not change the video setting here: the video-type list has a single YPbPr mode (NTSC/PAL variants only exist for Y/C).', 'Tu región no cambia el ajuste de vídeo aquí: la lista de tipos de vídeo tiene un único modo YPbPr (las variantes NTSC/PAL solo existen para Y/C).')]);
    if (st.display === 'ypbpr' || st.display === 'rgsb') heads.push(['unv', L(lang, 'Not covered by the wiki: some component inputs only lock to 480i/480p, while retro cores usually output 15 kHz (240p). If you get no picture, try SCART RGB if the TV has it, or put an OSSC / RetroTINK in between.', 'No lo cubre la wiki: algunas entradas de componente solo enganchan 480i/480p, mientras que los cores retro suelen sacar 15 kHz (240p). Si no hay imagen, prueba SCART RGB si la TV lo tiene, o intercala un OSSC / RetroTINK.')]);
    if ((st.display === 'svideo' || st.display === 'composite') && st.region === 'pal') heads.push(['warn', L(lang, 'Y/C PAL exists in the video-type table but is not offered in the Pocket menu options (only Y/C NTSC is).', 'Y/C PAL existe en la tabla de tipos de vídeo, pero no se ofrece en las opciones del menú de la Pocket (solo Y/C NTSC).')]);
    if (cids.indexOf('guncon') >= 0) heads.push(['warn', L(lang, 'The GunCon needs the sync cable (Pocket link port → RCA); without it the core cannot give the gun its sync signal. You can check the gun with the G-Con45 test in Analogizer Toolbox.', 'La GunCon necesita el cable de sincronismo (puerto link de la Pocket → RCA); sin él el core no puede darle la señal de sincronismo. Puedes comprobar la pistola con el test G-Con45 del Analogizer Toolbox.')]);
    if (cids.indexOf('justifier') >= 0) heads.push(['unv', L(lang, 'Mega Drive light-gun support is reported by the author but is not in the public wiki yet, and the Sega Menacer is not documented — check the SMS core README.', 'El soporte de pistola de Mega Drive lo indica el autor pero aún no está en la wiki pública, y el Sega Menacer no está documentado: consulta el README del core SMS.')]);
    if (cids.indexOf('psx') >= 0) heads.push(['', L(lang, 'PSX pad support depends on the core — check its README.', 'El soporte de mandos PSX depende del core: consulta su README.')]);
    if (cids.indexOf('pce') >= 0) heads.push(['warn', L(lang, 'PC Engine pads do not work without the PC Engine cable harness.', 'Los mandos PC Engine no funcionan sin el arnés de cable PC Engine.')]);
    if (cids.indexOf('n64') >= 0) heads.push(['', L(lang, 'N64 needs the N64 cable harness; the cores with N64 support are MIRLO64, MiraxPocket, XaindSleena, Sega X Board, World Rally and World Rally 2.', 'N64 necesita el arnés de cable N64; los cores con soporte N64 son MIRLO64, MiraxPocket, XaindSleena, Sega X Board, World Rally y World Rally 2.')]);
    if (heads.length) {
      root.append(h('h5', { text: L(lang, 'Heads-up', 'Ojo con esto') }));
      const ul = h('ul');
      heads.forEach(x => ul.append(li(x[0], x[1])));
      root.append(ul);
    }

    const links = h('div', { class: 'links' });
    links.append(link('video.html', L(lang, 'Video outputs →', 'Salidas de vídeo →')));
    if (cs.length) links.append(link('snac.html', L(lang, 'Controllers →', 'Mandos →')), link('cores.html', 'Cores →'));
    links.append(link('setup.html', L(lang, 'Setup →', 'Configuración →')));
    root.append(links);
    return root;
  }

  /* ---------------- replies ---------------- */
  const DISPLAY_CHIPS = ['scart', 'ypbpr', 'svideo', 'composite', 'vga', 'hdmi'];
  const CTRL_CHIPS = ['snes', 'nes', 'db15', 'pce', 'psx', 'n64', 'none'];

  function starterChips(lang) {
    return lang === 'es' ? [
      { label: 'Tengo un mando SNES y una TV CRT americana con conexión YPbPr', text: 'Tengo un mando SNES y una TV CRT americana con conexión YPbPr, ¿qué necesito para usarlos con Analogizer?' },
      { label: '¿Qué cable necesito para una TV con SCART?', text: '¿Qué cable necesito para una TV con SCART?' },
      { label: '¿Qué es SOG?', text: '¿Qué es SOG?' },
      { label: '¿Qué cores soportan N64?', text: '¿Qué cores soportan N64?' },
      { label: '¿Cómo lo configuro?', text: '¿Cómo lo configuro?' }
    ] : [
      { label: 'I have a SNES pad and a US CRT with component (YPbPr)', text: 'I have a SNES controller and an American CRT TV with YPbPr component input. What do I need to use them with Analogizer?' },
      { label: 'Which cable for a SCART TV?', text: 'Which cable do I need for a SCART TV?' },
      { label: 'What is SOG?', text: 'What is SOG?' },
      { label: 'Which cores support N64?', text: 'Which cores support N64?' },
      { label: 'How do I configure it?', text: 'How do I configure it?' }
    ];
  }

  function chipLabelDisplay(id, lang) {
    const short = { scart: ['SCART', 'SCART'], ypbpr: ['Component (YPbPr)', 'Componente (YPbPr)'], svideo: ['S-Video', 'S-Video'], composite: ['Composite', 'Compuesto'], vga: ['VGA monitor', 'Monitor VGA'], hdmi: ['HDMI-only TV', 'TV solo HDMI'] }[id];
    return short ? L(lang, short[0], short[1]) : id;
  }
  function chipLabelCtrl(id, lang) {
    if (id === 'none') return L(lang, 'No controller (Pocket buttons)', 'Sin mando (botones de la Pocket)');
    const m = { snes: 'SNES', nes: 'NES', db15: 'DB15 / Neo Geo', pce: 'PC Engine', psx: 'PlayStation', n64: 'N64' };
    return m[id] || id;
  }

  function kitReply(lang) {
    const d = S.display ? AZ.displays[S.display] : null;
    const cs = S.ctrl.filter(c => c !== 'none');
    const intro = d && (cs.length || S.ctrl.indexOf('none') >= 0)
      ? L(lang, 'Here is what you need for ' + tr(d.label, lang) + (cs.length ? ' + ' + cs.map(c => tr(AZ.controllers[c].label, lang)).join(' + ') : '') + ':',
        'Esto es lo que necesitas para ' + tr(d.label, lang) + (cs.length ? ' + ' + cs.map(c => tr(AZ.controllers[c].label, lang)).join(' + ') : '') + ':')
      : L(lang, 'Got it. Here is the part I can already tell you:', 'Entendido. Esto es lo que ya puedo decirte:');
    const parts = [intro, kitNode(S, lang)];
    let chips = [];
    if (!d) {
      parts.push(L(lang, 'Which input does your TV or monitor have?', '¿Qué entrada tiene tu TV o monitor?'));
      chips = DISPLAY_CHIPS.map(id => ({ label: chipLabelDisplay(id, lang), set: { display: id } }));
    } else if (!cs.length && S.ctrl.indexOf('none') < 0) {
      parts.push(L(lang, 'Which controller do you want to use with it?', '¿Qué mando quieres usar con ella?'));
      chips = CTRL_CHIPS.map(id => ({ label: chipLabelCtrl(id, lang), set: { ctrl: [id] } }));
    } else {
      chips = [
        { label: L(lang, 'Which cores support it?', '¿Qué cores lo soportan?'), action: 'cores' },
        { label: L(lang, 'How do I configure it?', '¿Cómo lo configuro?'), text: L(lang, 'How do I configure it?', '¿Cómo lo configuro?') },
        { label: L(lang, 'Start over', 'Empezar de nuevo'), text: L(lang, 'start over', 'empezar de nuevo') }
      ];
    }
    const gun = cs.some(id => GUNS.indexOf(id) >= 0);
    const mood = !d ? 'crt' : (!cs.length && S.ctrl.indexOf('none') < 0) ? 'pad' : gun ? 'aim' : 'thumbs';
    return { lang, parts, chips, mood, kind: 'kit' };
  }

  function coresReply(ids, lang) {
    const real = ids.filter(i => i !== 'none');
    const list = real.length ? coresFor(real) : AZ.cores;
    const label = real.map(i => tr(AZ.controllers[i].label, lang)).join(' + ');
    if (!list.length) return { lang, parts: [L(lang, 'No core in the list supports all of those at once.', 'Ningún core de la lista soporta todo eso a la vez.')], chips: starterChips(lang), mood: 'sorry', kind: 'cores' };
    const node = h('div', { class: 'kit' });
    const ul = h('ul');
    list.slice(0, 12).forEach(c => ul.append(h('li', null, h('b', { text: c.n }), ' ' + c.v + ' · ' + tr(AZ.configLabel[c.c], lang) + (tr(c.note, lang) ? ' — ' + tr(c.note, lang) : ''))));
    node.append(ul);
    if (list.length > 12) node.append(h('div', { class: 'links' }, link('cores.html', L(lang, '+' + (list.length - 12) + ' more →', '+' + (list.length - 12) + ' más →'))));
    else node.append(h('div', { class: 'links' }, link('cores.html', L(lang, 'Full core list →', 'Lista completa de cores →'))));
    return {
      lang, parts: [real.length ? L(lang, list.length + ' core(s) in the list support ' + label + ':', list.length + ' core(s) de la lista soportan ' + label + ':') : L(lang, 'All cores in the list:', 'Todos los cores de la lista:'), node,
        L(lang, 'The list is a snapshot of the wiki and may lag behind new releases.', 'La lista es una copia de la wiki y puede ir por detrás de las novedades.')],
      chips: [{ label: L(lang, 'How do I configure it?', '¿Cómo lo configuro?'), text: L(lang, 'How do I configure it?', '¿Cómo lo configuro?') }],
      mood: 'point', kind: 'cores'
    };
  }

  function faqReply(f, lang) {
    const more = h('div', { class: 'links' }, link(f.go, L(lang, 'Read more →', 'Más información →')));
    return { lang, parts: [tr(f.a, lang), more], chips: starterChips(lang).slice(2, 5), mood: FAQ_MOOD[f.id] || 'explain', kind: 'faq' };
  }

  function fallbackReply(lang) {
    return {
      lang,
      parts: [L(lang,
        'I could not find that in the Analogizer docs, and I would rather not guess. Try rephrasing, pick a topic below, or ask the community.',
        'No he encontrado eso en la documentación de Analogizer y prefiero no inventarme nada. Prueba a reformularlo, elige un tema o pregunta en la comunidad.')],
      chips: starterChips(lang), mood: 'confused', kind: 'fallback'
    };
  }

  function route(text) {
    const t = norm(text);
    const lang = detectLang(text, t);
    S.lang = lang;
    if (RESET.some(k => has(t, k))) {
      resetState();
      return { lang, parts: [L(lang, 'Done — fresh start. What display and controller do you have?', 'Hecho, empezamos de cero. ¿Qué pantalla y qué mando tienes?')], chips: starterChips(lang), mood: 'wink', hold: 4000 };
    }
    if (GREET.test(t) && t.split(' ').length <= 4) return { lang, parts: [greeting(lang)], chips: starterChips(lang), mood: 'wave', hold: 3500 };
    if (THANKS.test(t) && t.split(' ').length <= 5) return { lang, parts: [L(lang, 'You’re welcome! Ask me anything else about Analogizer whenever you like.', '¡De nada! Pregúntame lo que quieras sobre Analogizer cuando quieras.')], chips: starterChips(lang).slice(0, 3), mood: 'love', hold: 5000 };

    const e = parse(t);
    const hasEnt = !!(e.display || e.ctrl.length);
    const intent = INTENT.some(k => has(t, k));
    const coresQ = CORESW.some(k => has(t, k));

    if (hasEnt && coresQ && !e.display) return coresReply(e.ctrl, lang);
    if (hasEnt) {
      if (!intent) { const f = faqMatch(t); if (f) return faqReply(f, lang); }
      merge(e);
      return kitReply(lang);
    }
    const f = faqMatch(t);
    if (f) return faqReply(f, lang);
    if (coresQ) return coresReply(S.ctrl, lang);
    return fallbackReply(lang);
  }

  function greeting(lang) {
    return L(lang,
      'Hi, I’m Analogizer Jr. Tell me which display and controller you have and I’ll work out what you need — or ask me anything about Analogizer.',
      'Hola, soy Analogizer Jr. Cuéntame qué pantalla y qué mando tienes y te digo qué necesitas, o pregúntame lo que quieras sobre Analogizer.');
  }

  /* ---------------- mascot: Analogizer Jr. (see jr.js) ---------------- */
  function avatar(opts) {
    const host = h('span', { class: 'jr' });
    const inst = window.Jr ? window.Jr.create(host, opts || {}) : null;
    return { host, inst };
  }

  /* ---------------- chat UI ---------------- */
  const UI = {
    en: { sub: 'Analogizer guide · answers from the docs', ph: 'Ask about cables, controllers, cores…', send: 'Send', foot: 'Runs in your browser — nothing is sent anywhere. If I am not sure, I will say so.', bubble: 'Need a hand? Ask me.', close: 'Close', label: 'Analogizer assistant' },
    es: { sub: 'Guía de Analogizer · responde desde la documentación', ph: 'Pregunta por cables, mandos, cores…', send: 'Enviar', foot: 'Funciona en tu navegador: no se envía nada. Si no lo sé, te lo digo.', bubble: '¿Te echo una mano? Pregúntame.', close: 'Cerrar', label: 'Asistente de Analogizer' }
  };

  function mount(opts) {
    opts = opts || {};
    const ui = UI[PAGE_LANG];
    const embed = !!opts.container;
    const log = h('div', { class: 'ana-log', role: 'log', 'aria-live': 'polite' });
    const chipsBox = h('div', { class: 'chips' });
    const input = h('input', { type: 'text', placeholder: ui.ph, 'aria-label': ui.ph, autocomplete: 'off', maxlength: '300' });
    const form = h('form', { class: 'ana-form' }, input, h('button', { type: 'submit', text: ui.send }));
    const closeBtn = h('button', { class: 'x', type: 'button', 'aria-label': ui.close, text: '×' });
    const headJr = avatar({ track: true });
    headJr.host.setAttribute('data-click', '1');
    const head = h('div', { class: 'ana-head' }, headJr.host, h('div', null, h('b', { text: 'Analogizer Jr.' }), h('small', { text: ui.sub })), embed ? null : closeBtn);
    const panel = h('div', { class: 'ana-panel' + (embed ? ' ana-embed' : ''), role: 'region', 'aria-label': ui.label }, head, log, chipsBox, form, h('div', { class: 'ana-foot', text: ui.foot }));
    let busy = false, skip = false, started = false; const queue = [];
    const avatars = [headJr.inst];
    const mood = (name, ms) => avatars.forEach(a => a && a.react(name, ms || 0));
    const talk = on => avatars.forEach(a => a && (on ? a.talk(120000) : a.stopTalk()));
    const SURPRISES = ['cheer', 'wink', 'happy', 'love', 'wave', 'idea'];
    headJr.host.addEventListener('click', () => mood(SURPRISES[Math.floor(Math.random() * SURPRISES.length)], 2200));
    input.addEventListener('input', () => { if (!busy) mood('listen', 2000); });

    const scroll = () => { log.scrollTop = log.scrollHeight; };
    function addMsg(kind, content, wide) {
      const m = h('div', { class: 'msg ' + kind + (wide ? ' wide' : '') });
      if (content != null) m.append(content.nodeType ? content : document.createTextNode(content));
      log.append(m); scroll(); return m;
    }
    function typeInto(el, text) {
      return new Promise(res => {
        if (REDUCED || skip || text.length > 700) { el.textContent = text; return res(); }
        const words = text.split(' '); let i = 0;
        el.addEventListener('click', () => { skip = true; }, { once: true });
        (function tick() {
          if (skip) { el.textContent = text; return res(); }
          i = Math.min(words.length, i + 2);
          el.textContent = words.slice(0, i).join(' '); scroll();
          if (i >= words.length) return res();
          setTimeout(tick, 28);
        })();
      });
    }
    function renderChips(chips) {
      chipsBox.textContent = '';
      (chips || []).forEach(c => chipsBox.append(h('button', { class: 'chip', type: 'button', text: c.label, onclick: () => pick(c) })));
    }
    async function play(reply) {
      busy = true; skip = false; renderChips([]);
      mood(reply.mood || 'happy'); talk(true);
      for (const p of reply.parts) {
        if (typeof p === 'string') await typeInto(addMsg('bot', ''), p);
        else addMsg('bot', p, true);
        scroll();
      }
      talk(false); mood(reply.mood || 'happy', reply.hold || 10000);
      renderChips(reply.chips); busy = false; skip = false;
      if (queue.length) handle(queue.shift());
    }
    /* he "works on it" for a moment before answering: thinking (kit) or searching (docs) */
    function answer(reply) {
      const pose = reply.kind === 'kit' ? 'think' : (reply.kind === 'cores' || reply.kind === 'faq' || reply.kind === 'fallback') ? 'search' : null;
      if (!pose || REDUCED) return play(reply);
      busy = true; renderChips([]); mood(pose);
      setTimeout(() => play(reply), 650);
    }
    function handle(fn) { if (busy) { skip = true; queue.push(fn); return; } fn(); }

    function sendText(text) {
      text = text.trim(); if (!text) return;
      handle(() => { addMsg('me', text); answer(route(text)); });
    }
    function pick(c) {
      handle(() => {
        addMsg('me', c.label);
        if (c.set) {
          if (c.set.display) S.display = c.set.display;
          if (c.set.ctrl) S.ctrl = c.set.ctrl;
          answer(kitReply(S.lang || PAGE_LANG));
        } else if (c.action === 'cores') answer(coresReply(S.ctrl, S.lang || PAGE_LANG));
        else answer(route(c.text || c.label));
      });
    }
    form.addEventListener('submit', e => { e.preventDefault(); const v = input.value; input.value = ''; sendText(v); });

    function start() {
      if (started) return; started = true;
      play({ lang: PAGE_LANG, parts: [greeting(PAGE_LANG)], chips: starterChips(PAGE_LANG), mood: 'wave', hold: 3500 });
    }

    if (embed) {
      opts.container.append(panel); start();
      return { ask: sendText, panel };
    }
    /* floating widget */
    const fabJr = avatar({ track: true, sleep: true });
    avatars.push(fabJr.inst);
    const fab = h('button', { class: 'ana-fab', type: 'button', 'aria-label': ui.label }, h('span', { class: 'bubble', text: ui.bubble }), fabJr.host);
    if (fabJr.inst) {
      setTimeout(() => fabJr.inst.react('wave', 2600), 700);
      fab.addEventListener('pointerenter', () => fabJr.inst.react('wave', 1800));
    }
    const open = () => { panel.classList.add('open'); fab.classList.add('hidden'); start(); setTimeout(() => input.focus(), 50); };
    const close = () => { panel.classList.remove('open'); fab.classList.remove('hidden'); };
    fab.addEventListener('click', open); closeBtn.addEventListener('click', close);
    document.addEventListener('keydown', e => { if (e.key === 'Escape' && panel.classList.contains('open')) close(); });
    document.body.append(fab, panel);
    setTimeout(() => fab.classList.add('quiet'), 9000);
    document.querySelectorAll('[data-open-ana]').forEach(b => b.addEventListener('click', e => { e.preventDefault(); open(); }));
    return { open, close, ask: sendText, panel };
  }

  window.AzAssistant = { mount, kitNode, avatar, parse: t => parse(norm(t)), route, state: S, PAGE_LANG, starterChips, chipLabelDisplay, chipLabelCtrl };
})();
