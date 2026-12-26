// Wielkanoc: pisanki i kicający zajączek od soboty 27.03.2027 do poniedziałku 29.03.2027 włącznie (czas polski), potem same znikają.
// Nie zasłania kliknięć i nie działa u osób, które wyłączyły animacje w systemie.
// Podgląd poza sezonem: dopisz ?wielkanoc na końcu adresu strony.
(() => {
  const FROM = Date.parse('2027-03-27T00:00:00+01:00');
  const TO = Date.parse('2027-03-30T00:00:00+02:00'); // 28.03 zmiana czasu na letni
  const preview = new URLSearchParams(location.search).has('wielkanoc');
  const season = () => preview || (Date.now() >= FROM && Date.now() < TO);
  if (!season()) return;
  const calm = matchMedia('(prefers-reduced-motion: reduce)');
  const COLORS = [['#F7C6D9', '#D9578F'], ['#FFE08A', '#E08A1E'], ['#BFE3C0', '#3F9A63'], ['#BFDDF5', '#3B7FC4'], ['#D9CCF5', '#7B5CC4']];
  const PAUSE = 9; // sekundy między przejściami zajączka

  const canvas = document.createElement('canvas');
  canvas.id = 'easter';
  canvas.setAttribute('aria-hidden', 'true');
  canvas.style.cssText = 'position:fixed;inset:0;width:100%;height:100%;pointer-events:none;z-index:900';
  const ctx = canvas.getContext('2d');
  let w = 0, h = 0, eggs = [], raf = 0, last = 0;
  let bunny = { dir: 1, x: -50, phase: 0, wait: 1 };

  const egg = (y) => {
    const r = 7 + Math.random() * 7;
    return { x: Math.random() * w, y, r, v: 14 + r * 1.6 + Math.random() * 10, sway: 8 + Math.random() * 16,
      phase: Math.random() * 6.28, tilt: Math.random() - .5, color: COLORS[Math.floor(Math.random() * COLORS.length)],
      pattern: Math.floor(Math.random() * 3) };
  };
  const resize = () => {
    const dpr = Math.min(devicePixelRatio || 1, 2), oldW = w;
    w = innerWidth; h = innerHeight;
    canvas.width = w * dpr; canvas.height = h * dpr;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    const count = Math.round(Math.min(22, Math.max(9, w / 60)));
    if (oldW) eggs.forEach(e => { e.x *= w / oldW; });
    eggs.length = Math.min(eggs.length, count);
    while (eggs.length < count) eggs.push(egg(Math.random() * h));
  };
  const drawEgg = (e) => {
    const [base, accent] = e.color, r = e.r;
    ctx.save();
    ctx.globalAlpha = .88;
    ctx.translate(e.x + Math.sin(e.phase) * e.sway, e.y);
    ctx.rotate(e.tilt + Math.sin(e.phase) * .35);
    ctx.beginPath();
    ctx.moveTo(0, -r * 1.35);
    ctx.bezierCurveTo(r * .7, -r * 1.35, r, -r * .2, r, r * .25);
    ctx.bezierCurveTo(r, r * 1.35, -r, r * 1.35, -r, r * .25);
    ctx.bezierCurveTo(-r, -r * .2, -r * .7, -r * 1.35, 0, -r * 1.35);
    ctx.fillStyle = base; ctx.fill();
    ctx.save();
    ctx.clip();
    ctx.strokeStyle = ctx.fillStyle = accent;
    ctx.lineWidth = r * .22;
    ctx.beginPath();
    if (e.pattern === 0) { // paski
      for (const y of [-.45, .1, .65]) { ctx.moveTo(-r, y * r); ctx.lineTo(r, y * r); }
      ctx.stroke();
    } else if (e.pattern === 1) { // kropki
      for (const [x, y] of [[0, -.75], [-.45, -.2], [.45, -.2], [0, .3], [-.6, .6], [.6, .6]]) {
        ctx.moveTo(x * r, y * r); ctx.arc(x * r, y * r, r * .17, 0, 6.29);
      }
      ctx.fill();
    } else { // zygzak
      for (const y of [-.2, .45]) for (let i = -4; i <= 4; i++) ctx[i === -4 ? 'moveTo' : 'lineTo'](i * r * .27, (y + (i % 2 ? .16 : -.16)) * r);
      ctx.stroke();
    }
    ctx.restore();
    ctx.restore();
  };
  const oval = (x, y, rx, ry, angle, fill) => {
    ctx.beginPath(); ctx.ellipse(x, y, rx, ry, angle, 0, 6.29);
    ctx.fillStyle = fill; ctx.fill();
  };
  const drawBunny = () => {
    const air = Math.abs(Math.sin(bunny.phase)), fur = '#C9A98A', light = '#F6E9DC', dark = '#A9866A';
    ctx.save();
    ctx.translate(bunny.x, h - 5 - air * 24);
    ctx.scale(bunny.dir, 1);
    ctx.rotate(-Math.cos(bunny.phase) * Math.sign(Math.sin(bunny.phase) || 1) * .16);
    oval(-19, -13, 5.5, 5.5, 0, light);                       // ogonek
    oval(8, -38, 3.8, 12, -.45 - air * .35, dark);            // dalsze ucho
    oval(-2, -13, 17, 12, -.12, fur);                         // tułów
    oval(-9 - air * 5, -3, 9, 3.6, air * .5, dark);           // tylna łapa
    oval(11 + air * 4, -3, 5.5, 2.8, -air * .5, dark);        // przednia łapa
    oval(14, -24, 10, 9, .1, fur);                            // głowa
    oval(13, -40, 4, 12.5, -.15 - air * .35, fur);            // bliższe ucho
    oval(13, -40, 1.9, 8.5, -.15 - air * .35, '#F0B9C4');
    oval(19, -20.5, 4.4, 3.4, 0, light);                      // pyszczek
    oval(17, -26, 1.5, 1.9, 0, '#2A1F33');                    // oko
    oval(23, -22.5, 1.6, 1.2, 0, '#D9578F');                  // nosek
    ctx.restore();
  };
  const frame = (t) => {
    if (!season()) { stop(); return; }
    const dt = Math.min((t - last) / 1000, .05); last = t;
    ctx.clearRect(0, 0, w, h);
    eggs.forEach((e, i) => {
      e.y += e.v * dt; e.phase += dt * .7;
      if (e.y > h + 24) eggs[i] = e = egg(-24);
      drawEgg(e);
    });
    if (bunny.wait > 0) bunny.wait -= dt;
    else {
      bunny.phase += dt * 5.2;
      // na ziemi zwalnia, w powietrzu leci dalej
      bunny.x += bunny.dir * dt * (25 + 130 * Math.abs(Math.sin(bunny.phase)));
      if (bunny.x > w + 50 || bunny.x < -50) bunny = { dir: -bunny.dir, x: bunny.dir > 0 ? w + 50 : -50, phase: 0, wait: PAUSE };
      else drawBunny();
    }
    raf = requestAnimationFrame(frame);
  };
  const stop = () => { cancelAnimationFrame(raf); raf = 0; canvas.remove(); };
  const start = () => {
    if (raf || calm.matches || document.hidden || !season()) return;
    if (preview) document.getElementById('snow')?.style.setProperty('display', 'none');
    document.body.append(canvas);
    resize(); last = performance.now(); raf = requestAnimationFrame(frame);
  };
  const update = () => { stop(); start(); };
  addEventListener('resize', () => { if (raf) resize(); });
  document.addEventListener('visibilitychange', update);
  calm.addEventListener('change', update);
  start();
})();
