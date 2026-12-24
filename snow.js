// Świąteczny śnieg: od 24.12.2026 do 1.01.2027 włącznie (czas polski), potem sam znika.
// Nie zasłania kliknięć i nie działa u osób, które wyłączyły animacje w systemie.
(() => {
  const FROM = Date.parse('2026-12-24T00:00:00+01:00');
  const TO = Date.parse('2027-01-02T00:00:00+01:00');
  const season = () => Date.now() >= FROM && Date.now() < TO;
  if (!season()) return;
  const calm = matchMedia('(prefers-reduced-motion: reduce)');
  const dark = matchMedia('(prefers-color-scheme: dark)');

  const canvas = document.createElement('canvas');
  canvas.id = 'snow';
  canvas.setAttribute('aria-hidden', 'true');
  canvas.style.cssText = 'position:fixed;inset:0;width:100%;height:100%;pointer-events:none;z-index:900';
  const ctx = canvas.getContext('2d');
  let w = 0, h = 0, flakes = [], raf = 0, last = 0;

  const flake = (y) => {
    const r = 2 + Math.random() * Math.random() * 9;
    return { x: Math.random() * w, y, r, v: 16 + r * 4 + Math.random() * 14, sway: 8 + Math.random() * 18,
      phase: Math.random() * 6.28, angle: Math.random() * 6.28, spin: (Math.random() - .5) * .8, alpha: .45 + Math.random() * .4 };
  };
  const resize = () => {
    const dpr = Math.min(devicePixelRatio || 1, 2), oldW = w;
    w = innerWidth; h = innerHeight;
    canvas.width = w * dpr; canvas.height = h * dpr;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    const count = Math.round(Math.min(60, Math.max(22, w / 22)));
    if (oldW) flakes.forEach(f => { f.x *= w / oldW; });
    flakes.length = Math.min(flakes.length, count);
    while (flakes.length < count) flakes.push(flake(Math.random() * h));
  };
  const draw = (f) => {
    ctx.globalAlpha = f.alpha;
    ctx.save();
    ctx.translate(f.x + Math.sin(f.phase) * f.sway, f.y);
    ctx.beginPath();
    if (f.r < 4) { ctx.arc(0, 0, f.r * .7, 0, 6.29); ctx.fill(); }
    else {
      // sześcioramienny płatek
      ctx.rotate(f.angle);
      ctx.lineWidth = Math.max(1, f.r * .14);
      for (let i = 0; i < 6; i++) {
        ctx.rotate(Math.PI / 3);
        ctx.moveTo(0, 0); ctx.lineTo(0, -f.r);
        ctx.moveTo(-f.r * .28, -f.r * .88); ctx.lineTo(0, -f.r * .58); ctx.lineTo(f.r * .28, -f.r * .88);
      }
      ctx.stroke();
    }
    ctx.restore();
  };
  const frame = (t) => {
    if (!season()) { stop(); return; }
    const dt = Math.min((t - last) / 1000, .05); last = t;
    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = ctx.strokeStyle = dark.matches ? '#F1EDF8' : '#A99BD0';
    ctx.lineCap = 'round';
    flakes.forEach((f, i) => {
      f.y += f.v * dt; f.phase += dt * .7; f.angle += f.spin * dt;
      if (f.y > h + 14) flakes[i] = f = flake(-14);
      draw(f);
    });
    raf = requestAnimationFrame(frame);
  };
  const stop = () => { cancelAnimationFrame(raf); raf = 0; canvas.remove(); };
  const start = () => {
    if (raf || calm.matches || document.hidden || !season()) return;
    document.body.append(canvas);
    resize(); last = performance.now(); raf = requestAnimationFrame(frame);
  };
  const update = () => { stop(); start(); };
  addEventListener('resize', () => { if (raf) resize(); });
  document.addEventListener('visibilitychange', update);
  calm.addEventListener('change', update);
  start();
})();
