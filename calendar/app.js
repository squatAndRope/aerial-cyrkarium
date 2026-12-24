/* Aerial Events · logika strony
   Teksty i słowniki: i18n.js (window.AE_TEXTS). Konfiguracja: config.js (window.AE_CONFIG).
   Dane: Supabase (tabela public.events; kto co może, pilnują reguły RLS w bazie).
   Widoki: #events (kalendarz), #add (dodaj/popraw), #mine (moje), #admin (zatwierdzanie). */
(function () {
  "use strict";
  // treść strony w samym HTML (tools/prerender.py) jest dla wyszukiwarek; aplikacja rysuje własną
  { const seo = document.getElementById("seo-static"); if (seo) seo.remove(); }

  const TEXTS = window.AE_TEXTS;
  const CFG = window.AE_CONFIG || {};

  // Listy opcji biorą się z kluczy w i18n.js, więc nowy typ czy dyscyplinę dopisuje się w jednym miejscu.
  const TYPES = Object.keys(TEXTS.pl.types);
  const LEVELS = Object.keys(TEXTS.pl.levels);
  const AUDIENCES = Object.keys(TEXTS.pl.audiences); // all, adults, kids
  const DISCIPLINES = Object.keys(TEXTS.pl.disciplines).filter((k) => k !== "mixed"); // „Różne” tylko w starych wpisach
  const VIEWS = ["events", "add", "mine", "admin"];

  // ------------------------------------------------------------------
  // Narzędzia
  // ------------------------------------------------------------------
  const store = {
    get(k) { try { return localStorage.getItem(k); } catch (e) { return null; } },
    set(k, v) { try { localStorage.setItem(k, v); } catch (e) {} },
    del(k) { try { localStorage.removeItem(k); } catch (e) {} },
  };
  // język: zapamiętany wybór, a jeśli go nie ma, język przeglądarki
  function detectLang() {
    const saved = store.get("ac-lang");
    if (saved === "pl" || saved === "en" || saved === "uk") return saved;
    const nav = (navigator.language || "pl").toLowerCase();
    return nav.startsWith("pl") ? "pl" : nav.startsWith("uk") ? "uk" : "en";
  }
  let lang = detectLang();
  const t = () => TEXTS[lang]; // t().klucz → tekst w bieżącym języku
  const $ = (id) => document.getElementById(id);
  const el = (tag, cls, text) => { const n = document.createElement(tag); if (cls) n.className = cls; if (text != null) n.textContent = text; return n; };
  const btn = (cls, text, onClick) => { const b = el("button", "btn " + cls, text); b.type = "button"; if (onClick) b.addEventListener("click", onClick); return b; };
  const safeUrl = (u) => (typeof u === "string" && /^https?:\/\/[^\s/]+\.[^\s]+/i.test(u.trim())) ? u.trim() : null;
  const todayISO = () => { const d = new Date(); return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0"); };
  const parseD = (s) => { const [y, m, d] = s.split("-").map(Number); return new Date(y, m - 1, d); };
  const loc = () => (lang === "pl" ? "pl-PL" : lang === "uk" ? "uk-UA" : "en-GB");
  const fmt = (opts, s) => new Intl.DateTimeFormat(loc(), opts).format(parseD(s));
  const monthShort = (iso) => fmt({ month: "short" }, iso).replace(".", "");
  const weekdayShort = (iso) => fmt({ weekday: "short" }, iso);
  const isMultiDay = (e) => !!e.date_end && e.date_end !== e.date_start;
  // dyscypliny wydarzenia (nowa kolumna disciplines, a dla starych wpisów pojedyncze discipline)
  const discsOf = (e) => (Array.isArray(e.disciplines) && e.disciplines.length) ? e.disciplines : (e.discipline ? [e.discipline] : []);
  // klasy koloru typu: .typed włącza zabarwienie, .t-<typ> wybiera kolor (styles.css)
  const typeClass = (e) => (TYPES.includes(e.type) ? " typed t-" + e.type : "");

  // kraje do wyboru w formularzu (Polska pierwsza) i waluta, którą podpowiadamy po wyborze kraju
  const COUNTRIES = ["PL", "DE", "CZ", "SK", "LT", "LV", "EE", "UA", "AT", "CH", "HU", "IT", "ES", "PT", "FR", "BE", "NL", "LU",
    "GB", "IE", "DK", "SE", "NO", "FI", "RO", "BG", "HR", "SI", "RS", "GR", "CY", "MT", "IS", "US", "CA", "AU"];
  const CURRENCIES = ["PLN", "EUR", "GBP", "CHF", "CZK", "HUF", "SEK", "NOK", "DKK", "UAH", "USD"];
  const CURRENCY_OF = { PL: "PLN", GB: "GBP", CH: "CHF", CZ: "CZK", HU: "HUF", SE: "SEK", NO: "NOK", DK: "DKK", UA: "UAH", US: "USD" };
  const countryOf = (e) => (e && e.country) || "PL";
  const isAbroad = (e) => countryOf(e) !== "PL";
  const countryName = (c) => { try { return new Intl.DisplayNames([loc()], { type: "region" }).of(c) || c; } catch { return c; } };
  // miasto (+ kraj, jeśli za granicą)
  const placeOf = (e) => (isAbroad(e) ? [e.city, countryName(countryOf(e))].filter(Boolean).join(", ") : e.city);

  const state = {
    sb: null, user: null, isAdmin: false,
    events: [], eventsLoaded: false, eventsError: false,
    mine: [], pending: [],
    // where: pl = W Polsce (domyślnie), abroad = Za granicą, all = wszystko; link z ?with= / ?city= pokazuje wszystko
    filter: { where: (() => { const q = new URLSearchParams(location.search); const w = q.get("where");
        return ["pl", "abroad", "all"].includes(w) ? w : (q.get("with") || q.get("city") ? "all" : "pl"); })(), country: "",
      type: "", city: new URLSearchParams(location.search).get("city") || "", level: "", disc: "", aud: "", q: "", past: false,
      with: new URLSearchParams(location.search).get("with") || "" }, // with = prowadzący (slug z linku /calendar/?with=…)
    studios: [], studioById: {},
    view: "events", editing: null, authReady: false, mode: "list",
  };

  function notice(kind, msg) {
    const box = $("notice"); box.textContent = "";
    if (msg) box.appendChild(el("div", "notice " + kind, msg));
  }

  // ------------------------------------------------------------------
  // Teksty statyczne i przełącznik języka
  // ------------------------------------------------------------------
  function fillSelect(sel, pairs, placeholder) {
    const cur = sel.value;
    sel.textContent = "";
    if (placeholder) { const o = el("option", null, "—"); o.value = ""; sel.appendChild(o); }
    pairs.forEach(([v, l]) => { const o = el("option", null, l); o.value = v; sel.appendChild(o); });
    sel.value = cur;
  }
  function applyText() {
    document.documentElement.lang = lang;
    document.querySelectorAll("[data-i]").forEach((n) => { const v = t()[n.dataset.i]; if (typeof v === "string") n.textContent = v; });
    document.querySelectorAll("[data-ph]").forEach((n) => { n.placeholder = t()[n.dataset.ph]; });
    document.querySelectorAll("[data-aria]").forEach((n) => { n.setAttribute("aria-label", t()[n.dataset.aria]); });
    $("lang-pl").setAttribute("aria-pressed", String(lang === "pl"));
    $("lang-en").setAttribute("aria-pressed", String(lang === "en"));
    $("lang-uk").setAttribute("aria-pressed", String(lang === "uk"));
    fillSelect($("i-type"), TYPES.map((k) => [k, t().types[k]]), true);
    fillSelect($("i-level"), LEVELS.map((k) => [k, t().levels[k]]), true);
    renderLevelChips();
    renderDiscChecks();
    fillSelect($("f-level"), [["", t().allLevels]].concat(LEVELS.filter((k) => k !== "all").map((k) => [k, t().levels[k]])));
    fillSelect($("f-disc"), [["", t().allDisc]].concat(DISCIPLINES.map((k) => [k, t().disciplines[k]])));
    fillSelect($("f-aud"), [["", t().allAges], ["kids", t().audFilter.kids], ["adults", t().audFilter.adults]]);
    fillSelect($("i-aud"), AUDIENCES.map((k) => [k, t().audiences[k]]));
    if (!$("i-aud").value) $("i-aud").value = "all";
    fillSelect($("i-country"), COUNTRIES.map((c) => [c, countryName(c)]));
    if (!$("i-country").value) $("i-country").value = "PL";
    fillSelect($("i-currency"), CURRENCIES.map((c) => [c, c]));
    if (!$("i-currency").value) $("i-currency").value = "PLN";
    if (CFG.privacyUrl) $("privacy-link").href = CFG.privacyUrl;
    renderAll();
  }
  document.querySelectorAll("[data-lang]").forEach((b) => b.addEventListener("click", () => {
    lang = b.dataset.lang; store.set("ac-lang", lang); applyText();
  }));

  // ------------------------------------------------------------------
  // Nawigacja (#events, #add, #mine, #admin)
  // ------------------------------------------------------------------
  function viewFromHash() {
    const h = (location.hash || "").replace(/^#/, "");
    return VIEWS.includes(h) ? h : null;
  }
  function setView(v, push) {
    // panel admina: niezalogowany widzi logowanie, zalogowany nie-admin wraca do kalendarza
    if (v === "admin" && !state.isAdmin && state.authReady && state.user) v = "events";
    state.view = v;
    document.querySelectorAll("[role=tab]").forEach((a) => a.setAttribute("aria-selected", String(a.dataset.view === v)));
    VIEWS.forEach((x) => { $("view-" + x).hidden = x !== v; });
    if (push && location.hash !== "#" + v) history.replaceState(null, "", "#" + v);
    if (v !== "add" && state.editing) { state.editing = null; resetForm(); }
    renderAll();
  }
  window.addEventListener("hashchange", () => { const v = viewFromHash(); if (v) setView(v); });
  document.querySelectorAll("[role=tab]").forEach((a) => a.addEventListener("click", () => notice()));

  // ------------------------------------------------------------------
  // Konto (nagłówek)
  // ------------------------------------------------------------------
  function renderAccount() {
    const box = $("account"); box.textContent = "";
    if (!state.user) return;
    box.appendChild(el("span", "who", state.user.email || ""));
    box.appendChild(btn("link", t().logout, async () => { await state.sb.auth.signOut(); }));
  }

  function loginCard(textKey) {
    const card = el("div", "card");
    card.appendChild(el("h3", null, t().loginTitle));
    card.appendChild(el("p", null, t()[textKey]));
    const form = el("form", "login");
    const input = el("input"); input.type = "email"; input.required = true; input.autocomplete = "email";
    input.placeholder = t().email; input.id = "login-email-" + textKey;
    const send = el("button", "btn primary", t().sendLink); send.type = "submit";
    form.appendChild(input); form.appendChild(send);
    const msg = el("div");
    form.addEventListener("submit", async (e) => {
      e.preventDefault(); msg.textContent = "";
      const email = input.value.trim();
      if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) { msg.appendChild(el("div", "notice bad", t().badEmail)); return; }
      send.disabled = true;
      store.set("ae-after-login", state.view);
      const { error } = await state.sb.auth.signInWithOtp({
        email, options: { emailRedirectTo: location.origin + location.pathname, shouldCreateUser: true },
      });
      send.disabled = false;
      msg.appendChild(el("div", "notice " + (error ? "bad" : "ok"), error ? t().loginError : t().linkSent));
      if (error) console.error(error);
    });
    card.appendChild(form);
    const consent = el("p", "small");
    consent.appendChild(document.createTextNode(t().consent));
    const a = el("a", null, t().consentLink); a.href = CFG.privacyUrl || "#"; a.target = "_blank"; a.rel = "noopener";
    consent.appendChild(a); consent.appendChild(document.createTextNode("."));
    card.appendChild(consent);
    card.appendChild(msg);
    if (textKey === "loginTextAdmin") card.appendChild(passwordForm());
    return card;
  }

  function passwordForm() {
    const box = el("div", "pw-login");
    box.appendChild(el("p", "small", t().orPassword));
    const form = el("form", "login");
    const em = el("input"); em.type = "email"; em.autocomplete = "username"; em.placeholder = t().email; em.id = "pw-email";
    const pw = el("input"); pw.type = "password"; pw.autocomplete = "current-password"; pw.placeholder = t().password; pw.id = "pw-pass";
    const go = el("button", "btn ghost", t().signIn); go.type = "submit";
    form.appendChild(em); form.appendChild(pw); form.appendChild(go);
    const msg = el("div");
    form.addEventListener("submit", async (e) => {
      e.preventDefault(); msg.textContent = ""; go.disabled = true;
      const { error } = await state.sb.auth.signInWithPassword({ email: em.value.trim(), password: pw.value });
      go.disabled = false;
      if (error) msg.appendChild(el("div", "notice bad", t().badLogin));
      else store.set("ae-after-login", "admin");
    });
    box.appendChild(form); box.appendChild(msg);
    return box;
  }

  function passwordSettings() {
    const card = el("div", "card pw-settings");
    card.appendChild(el("h3", null, t().pwTitle));
    card.appendChild(el("p", null, t().pwText));
    const form = el("form", "login");
    const user = el("input"); user.type = "email"; user.autocomplete = "username"; user.value = state.user.email || ""; user.hidden = true;
    const pw = el("input"); pw.type = "password"; pw.autocomplete = "new-password"; pw.placeholder = t().pwNew; pw.id = "pw-new"; pw.minLength = 12;
    const save = el("button", "btn ghost", t().pwSave); save.type = "submit";
    form.appendChild(user); form.appendChild(pw); form.appendChild(save);
    const msg = el("div");
    form.addEventListener("submit", async (e) => {
      e.preventDefault(); msg.textContent = "";
      if (pw.value.length < 12) { msg.appendChild(el("div", "notice bad", t().pwShort)); return; }
      save.disabled = true;
      const { error } = await state.sb.auth.updateUser({ password: pw.value });
      save.disabled = false;
      if (error) { console.error(error); msg.appendChild(el("div", "notice bad", t().pwError)); return; }
      pw.value = ""; msg.appendChild(el("div", "notice ok", t().pwSaved));
    });
    card.appendChild(form); card.appendChild(msg);
    return card;
  }

  // wybór kilku dyscyplin (chipy z checkboxami)
  function selectedDiscs() {
    return [...document.querySelectorAll('#i-disc input[type=checkbox]:checked')].map((i) => i.value);
  }
  function renderDiscChecks(selected) {
    const box = $("i-disc");
    const keep = selected || selectedDiscs();
    box.textContent = "";
    DISCIPLINES.forEach((k) => {
      const lab = el("label", "chip check");
      const cb = el("input"); cb.type = "checkbox"; cb.value = k; cb.id = "disc-" + k; cb.checked = keep.includes(k);
      lab.appendChild(cb); lab.appendChild(document.createTextNode(" " + t().disciplines[k]));
      box.appendChild(lab);
    });
  }

  // poziom jako słupki: 1/2/3 rosnące, „wszystkie” = trzy równe
  function levelIcon(k) {
    const NS = "http://www.w3.org/2000/svg";
    const svg = document.createElementNS(NS, "svg");
    svg.setAttribute("viewBox", "0 0 14 14"); svg.setAttribute("width", "14"); svg.setAttribute("height", "14");
    svg.setAttribute("aria-hidden", "true"); svg.setAttribute("class", "lvl-ico lvl-" + k);
    const n = { beginner: 1, intermediate: 2, advanced: 3 }[k];
    [0, 1, 2].forEach((i) => {
      const h = k === "all" ? 8 : 5 + i * 4;
      const r = document.createElementNS(NS, "rect");
      r.setAttribute("x", String(1 + i * 4.5)); r.setAttribute("y", String(k === "all" ? 3 : 13 - h));
      r.setAttribute("width", "3"); r.setAttribute("height", String(h)); r.setAttribute("rx", "1");
      if (k !== "all" && i >= n) r.setAttribute("class", "off");
      svg.appendChild(r);
    });
    return svg;
  }
  function levelTag(k) {
    const tag = el("span", "tag lvl");
    tag.appendChild(levelIcon(k)); tag.appendChild(document.createTextNode(t().levels[k]));
    return tag;
  }
  function renderLevelChips() {
    const sel = $("i-level"), box = $("i-level-chips");
    box.textContent = "";
    LEVELS.forEach((k) => {
      const b = el("button", "chip lvl-chip"); b.type = "button";
      b.setAttribute("role", "radio"); b.setAttribute("aria-checked", String(sel.value === k));
      b.appendChild(levelIcon(k)); b.appendChild(document.createTextNode(t().levels[k]));
      b.addEventListener("click", () => { sel.value = k; renderLevelChips(); });
      box.appendChild(b);
    });
  }

  // opis zwinięty do 3 linijek z przyciskiem „Więcej”
  function setupClamps(root) {
    requestAnimationFrame(() => {
      root.querySelectorAll(".desc.clamp").forEach((p) => {
        const more = p.nextElementSibling;
        if (!more || !more.classList.contains("more")) return;
        more.hidden = !(p.scrollHeight > p.clientHeight + 2 || p.classList.contains("open"));
      });
    });
  }

  // ------------------------------------------------------------------
  // Wspólne kawałki wydarzenia (kafelek, okienko, lista admina i „Moje”)
  // ------------------------------------------------------------------
  // „24–25 paź”, „31 paź – 3 lis”, „24 paź”
  function dateRangeText(e) {
    const s = parseD(e.date_start);
    if (!isMultiDay(e)) return s.getDate() + " " + monthShort(e.date_start);
    const end = parseD(e.date_end);
    const sameMonth = end.getMonth() === s.getMonth() && end.getFullYear() === s.getFullYear();
    return sameMonth
      ? s.getDate() + "–" + end.getDate() + " " + monthShort(e.date_end)
      : s.getDate() + " " + monthShort(e.date_start) + " – " + end.getDate() + " " + monthShort(e.date_end);
  }
  function weekdayText(e) {
    return isMultiDay(e) ? weekdayShort(e.date_start) + "–" + weekdayShort(e.date_end) : weekdayShort(e.date_start);
  }
  // plakietka daty na kafelku i w okienku
  function dateChip(e) {
    const chip = el("div", "date-chip");
    chip.appendChild(el("span", "dc-main", dateRangeText(e)));
    chip.appendChild(el("span", "dc-wd", weekdayText(e)));
    return chip;
  }
  // pionowy „bilet” daty na liście admina i w „Moich wydarzeniach”: dzień / – / dzień
  function dateBlock(e) {
    const box = el("div", "date");
    const s = parseD(e.date_start);
    box.appendChild(el("span", "d", String(s.getDate())));
    if (isMultiDay(e)) {
      const end = parseD(e.date_end);
      const sameMonth = end.getMonth() === s.getMonth() && end.getFullYear() === s.getFullYear();
      if (!sameMonth) box.appendChild(el("span", "m", monthShort(e.date_start)));
      box.appendChild(el("span", "dash", "–"));
      box.appendChild(el("span", "d", String(end.getDate())));
      box.appendChild(el("span", "m", monthShort(e.date_end)));
    } else {
      box.appendChild(el("span", "m", monthShort(e.date_start)));
    }
    box.appendChild(el("span", "w", weekdayText(e)));
    return box;
  }
  function priceText(e) {
    if (e.is_free) return null;
    if (typeof e.price_pln !== "number") return null;
    const cur = e.currency || "PLN";
    if (cur === "PLN") return t().from + " " + e.price_pln.toLocaleString(loc()) + " zł";
    try { return t().from + " " + e.price_pln.toLocaleString(loc(), { style: "currency", currency: cur, maximumFractionDigits: 0 }); }
    catch { return t().from + " " + e.price_pln + " " + cur; }
    return null;
  }
  // etykiety: [status] typ, dyscypliny, poziom, bezpłatne
  // odwołane wydarzenie zostaje w kalendarzu: przekreślone, z plakietką i notką, bez przycisku „Zapisy”
  const isCancelled = (e) => !!e.cancelled_at;
  const cancelClass = (e) => (isCancelled(e) ? " is-cancelled" : "");
  function cancelNote(e) {
    if (!isCancelled(e)) return null;
    const box = el("div", "cancel-note");
    box.appendChild(el("strong", null, t().cancelledNote));
    if (e.cancel_note) { box.appendChild(document.createTextNode(" ")); box.appendChild(el("span", null, e.cancel_note)); }
    return box;
  }
  function eventTags(e, withStatus) {
    const tags = el("div", "tags");
    if (isCancelled(e)) tags.appendChild(el("span", "pill cancelled", t().cancelled));
    if (withStatus) tags.appendChild(el("span", "pill " + e.status, t().status[e.status]));
    if (t().types[e.type]) tags.appendChild(el("span", "tag type t-" + e.type, t().types[e.type]));
    discsOf(e).forEach((d) => { if (t().disciplines[d]) tags.appendChild(el("span", "tag", t().disciplines[d])); });
    if (t().levels[e.level]) tags.appendChild(levelTag(e.level));
    if (e.audience === "kids" || e.audience === "adults") tags.appendChild(el("span", "tag aud " + e.audience, t().audiences[e.audience]));
    if (e.is_free) tags.appendChild(el("span", "tag free", t().free));
    return tags;
  }
  // prowadzący: „Prowadzi: Olena Hawran, Sara Kreis”; nazwisko = link do wszystkich wydarzeń z tą osobą
  const peopleOf = (e) => (Array.isArray(e.instructors) ? e.instructors.filter(Boolean) : []);
  function parsePeople(v) {
    const out = [];
    (v || "").split(/[,;\n]+/).map((x) => x.trim().replace(/\s+/g, " ").slice(0, 80)).filter(Boolean)
      .forEach((x) => { if (!out.some((y) => y.toLowerCase() === x.toLowerCase())) out.push(x); });
    return out.slice(0, 10);
  }
  function whoLine(e, always) {
    const ps = peopleOf(e);
    if (!ps.length && !always) return null;
    const p = el("p", "who");
    if (!ps.length) return p; // pusta linijka: równe kafelki na komputerze
    p.appendChild(el("span", "who-label", t().withWho + ": "));
    ps.forEach((name, i) => {
      if (i) p.appendChild(document.createTextNode(", "));
      const a = el("a", null, name); a.href = "/calendar/?with=" + slugify(name);
      a.addEventListener("click", (ev) => { ev.preventDefault(); showPerson(name); });
      p.appendChild(a);
    });
    return p;
  }
  // filtr „wydarzenia z tą osobą”: pasek nad kalendarzem, adres /calendar/?with=<slug>
  function setPast(on) { state.filter.past = on; const c = $("f-past"); if (c) c.checked = on; }
  function personCounts(key) {
    const today = todayISO(); let up = 0, past = 0;
    state.events.forEach((e) => { if (peopleOf(e).some((p) => slugify(p) === key)) { if ((e.date_end || e.date_start) < today) past++; else up++; } });
    return { up, past };
  }
  // osoba bez nadchodzących wydarzeń: od razu pokaż jej minione
  function personPastDefault() { const c = personCounts(slugify(state.filter.with)); setPast(!c.up && c.past > 0); }
  function showPerson(name) {
    if (detailsDlg && detailsDlg.open) detailsDlg.close();
    state.filter.with = slugify(name);
    personPastDefault();
    history.replaceState(null, "", location.pathname + "?with=" + state.filter.with + location.hash);
    if (window.goatcounter && window.goatcounter.count) window.goatcounter.count({ path: "prowadzacy/" + state.filter.with, title: name, event: true });
    if (state.view !== "events") { location.hash = ""; setView("events"); }
    renderEvents();
    window.scrollTo(0, 0);
  }
  function renderWithBar() {
    const bar = $("with-bar"); if (!bar) return;
    const key = state.filter.with ? slugify(state.filter.with) : "";
    bar.textContent = ""; bar.hidden = !key;
    if (!key) return;
    let name = key;
    state.events.some((e) => peopleOf(e).some((p) => { if (slugify(p) === key) { name = p; return true; } return false; }));
    bar.appendChild(el("span", null, t().withBar + " "));
    bar.appendChild(el("strong", null, name));
    const c = personCounts(key);
    if (state.filter.past && c.up) bar.appendChild(btn("link", t().withUp(c.up), () => { setPast(false); renderEvents(); }));
    if (!state.filter.past && c.past) bar.appendChild(btn("link", t().withPast(c.past), () => { setPast(true); renderEvents(); }));
    const x = btn("ghost", t().withAll + " ✕", () => {
      state.filter.with = ""; setPast(false);
      if (new URLSearchParams(location.search).has("with")) history.replaceState(null, "", location.pathname + location.hash);
      renderEvents();
    });
    bar.appendChild(x);
  }
  // miasto · miejsce, cena, organizator, termin zapisów
  function eventMeta(e) {
    const meta = el("div", "meta");
    meta.appendChild(el("span", "where", [placeOf(e), e.venue].filter(Boolean).join(" · ")));
    const price = priceText(e); if (price) meta.appendChild(el("span", null, price));
    if (e.organizer) meta.appendChild(el("span", null, t().by + ": " + e.organizer));
    const st = e.studio_id && state.studioById[e.studio_id];
    if (st) meta.appendChild(studioChip(st));
    if (e.reg_deadline) meta.appendChild(el("span", null, t().deadline + " " + fmt({ day: "numeric", month: "long" }, e.reg_deadline)));
    return meta;
  }
  // ramka studia z mapy (wydarzenie odbywa się w tym studiu); link do profilu w zakładce Studia
  const LOGOS = CFG.supabaseUrl + "/storage/v1/object/public/logos/";
  function studioChip(s) {
    const a = el("a", "studio-chip"); a.href = "/studios/" + s.id;
    const badge = el("span", "sc-logo");
    if (s.logo_path) { const img = el("img"); img.src = LOGOS + s.logo_path; img.alt = ""; img.loading = "lazy"; badge.appendChild(img); }
    else badge.textContent = ((s.name || "").match(/[\p{L}\p{N}]/u) || ["•"])[0].toUpperCase();
    a.appendChild(badge);
    const txt = el("span", "sc-txt");
    txt.appendChild(el("strong", null, s.name));
    txt.appendChild(el("small", null, [s.city, s.address].filter(Boolean).join(" · ")));
    a.appendChild(txt);
    a.appendChild(el("span", "sc-go", t().studioProfile + " →"));
    return a;
  }
  // studia z mapy w podanym mieście (podpowiedzi w polu „Miejsce”)
  const studioLabel = (s) => s.name + (s.address ? ", " + s.address : "");
  function fillVenueHints() {
    const list = $("venue-list"); if (!list) return;
    const c = cityKey($("i-city").value);
    list.textContent = "";
    state.studios.filter((s) => c && cityKey(s.city) === c).forEach((s) => { const o = el("option"); o.value = studioLabel(s); list.appendChild(o); });
  }
  // przypięcie wydarzenia do studia: nazwa studia (albo „nazwa, adres”) wpisana w polu „Miejsce”, to samo miasto
  function matchStudio(venue, city) {
    const v = cityKey(venue), c = cityKey(city);
    if (!v || !c) return null;
    const inCity = state.studios.filter((s) => cityKey(s.city) === c);
    const hit = inCity.find((s) => v === cityKey(studioLabel(s))) || inCity.find((s) => v === cityKey(s.name))
      || inCity.find((s) => v.startsWith(cityKey(s.name) + ","));
    return hit ? hit.id : null;
  }

  // link do jednego wydarzenia: /calendar/?e=<tytuł>-<początek id>; gotowa strona z podglądem (p/events/…) podaje .htaccess
  const slugify = (x) => cityKey(x).replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 50).replace(/-+$/, "");
  const eventParam = (e) => [slugify(e.title || ""), String(e.id).slice(0, 8)].filter(Boolean).join("-");
  const eventUrl = (e) => "https://aerial.cyrkarium.com/calendar/?e=" + eventParam(e);
  function shareButton(e) {
    const b = btn("ghost share", t().share + " ↗");
    b.addEventListener("click", async () => {
      const url = eventUrl(e);
      if (window.goatcounter && window.goatcounter.count) window.goatcounter.count({ path: "udostepnij/" + e.id, title: e.title || "", event: true });
      // telefon: systemowe „Udostępnij” (Messenger, WhatsApp…); komputer: kopiowanie linku
      if (navigator.share) { try { await navigator.share({ title: e.title, url }); return; } catch (err) { if (err && err.name === "AbortError") return; } }
      try { await navigator.clipboard.writeText(url); b.textContent = t().linkCopied; }
      catch { window.prompt(t().copyLink, url); }
      setTimeout(() => { b.textContent = t().share + " ↗"; }, 2500);
    });
    return b;
  }
  // ---------------- kalendarz do subskrypcji (pliki .ics robi tools/ics.py co 6 godzin) ----------------
  let feedsPromise = null, subDlg = null;
  const loadFeeds = () => (feedsPromise = feedsPromise || fetch("/p/ics/feeds.json", { cache: "no-cache" }).then((r) => (r.ok ? r.json() : [])).catch(() => []));
  function feedLabel(f) {
    if (f.group === "type") return t().types[f.value] || f.label;
    if (f.group === "disc") return t().disciplines[f.value] || f.label;
    if (f.key === "abroad") return t().whereAbroad;
    if (f.group === "all") return t().subAll;
    return f.label;
  }
  async function openSubscribe() {
    const feeds = await loadFeeds();
    if (!subDlg) {
      subDlg = el("dialog", "details subscribe");
      subDlg.addEventListener("click", (ev) => { if (ev.target === subDlg) subDlg.close(); });
      subDlg.addEventListener("close", () => document.body.classList.remove("no-scroll"));
      document.body.appendChild(subDlg);
    }
    const dlg = subDlg; dlg.textContent = "";
    const inner = el("div", "details-inner");
    const head = el("div", "card-top");
    const h = el("h2", "ev-title", t().subTitle); h.id = "sub-title"; head.appendChild(h);
    const x = btn("ghost details-close", null, () => dlg.close()); x.setAttribute("aria-label", t().close); x.innerHTML = CLOSE_ICON;
    head.appendChild(x); inner.appendChild(head);
    dlg.setAttribute("aria-labelledby", "sub-title");
    inner.appendChild(el("p", "small", t().subLede));
    if (!feeds.length) { inner.appendChild(el("p", "notice bad", t().errLoad || t().errSave)); dlg.appendChild(inner); document.body.classList.add("no-scroll"); dlg.showModal(); return; }
    // wybór: wszystko / rodzaj / dyscyplina / miasto; domyślnie to, co jest teraz w filtrach
    const sel = el("select"); sel.setAttribute("aria-label", t().subPick);
    [["all", null], ["type", t().subByType], ["disc", t().subByDisc], ["city", t().subByCity]].forEach(([g, label]) => {
      const items = feeds.filter((f) => f.group === g); if (!items.length) return;
      const parent = label ? el("optgroup") : sel; if (label) { parent.label = label; sel.appendChild(parent); }
      items.forEach((f) => { const o = el("option", null, feedLabel(f) + " (" + f.count + ")"); o.value = f.key; parent.appendChild(o); });
    });
    const f = state.filter, pick = (k) => feeds.find((x) => x.key === k);
    const cur = (f.city && feeds.find((x) => x.group === "city" && x.value === f.city)) || (f.disc && pick("disc-" + f.disc)) || (f.type && pick("type-" + f.type)) || (f.where === "abroad" && pick("abroad")) || pick("all");
    if (cur) sel.value = cur.key;
    const field = el("label", "field"); field.appendChild(el("span", "small", t().subPick)); field.appendChild(sel); inner.appendChild(field);
    const acts = el("div", "card-actions sub-actions");
    const g = el("a", "btn primary", t().subGoogle + " ↗"); g.target = "_blank"; g.rel = "noopener";
    const ap = el("a", "btn ghost", t().subApple);
    const cp = btn("ghost", t().subCopy);
    acts.appendChild(g); acts.appendChild(ap); acts.appendChild(cp); inner.appendChild(acts);
    inner.appendChild(el("p", "small", t().subHint));
    const count = (what) => { if (window.goatcounter && window.goatcounter.count) window.goatcounter.count({ path: "subskrypcja/" + what + "/" + sel.value, title: "Kalendarz do subskrypcji", event: true }); };
    const update = () => {
      const feed = feeds.find((x) => x.key === sel.value) || feeds[0];
      const webcal = feed.url.replace(/^https?:/, "webcal:");
      g.href = "https://calendar.google.com/calendar/render?cid=" + encodeURIComponent(webcal);
      ap.href = webcal; cp.dataset.url = feed.url;
    };
    sel.addEventListener("change", update); update();
    g.addEventListener("click", () => count("google")); ap.addEventListener("click", () => count("apple"));
    cp.addEventListener("click", async () => {
      count("link");
      try { await navigator.clipboard.writeText(cp.dataset.url); cp.textContent = t().linkCopied; }
      catch { window.prompt(t().copyLink, cp.dataset.url); }
      setTimeout(() => { cp.textContent = t().subCopy; }, 2500);
    });
    dlg.appendChild(inner);
    document.body.classList.add("no-scroll");
    dlg.showModal(); x.focus();
  }
  $("subscribe-btn").addEventListener("click", openSubscribe);

  // wejście z linku do wydarzenia: otwórz jego okienko
  let openedFromLink = false;
  function openFromLink() {
    if (openedFromLink) return;
    const p = new URLSearchParams(location.search).get("e");
    if (!p) return;
    const id8 = p.split("-").pop();
    const e = state.events.find((x) => String(x.id).startsWith(id8));
    openedFromLink = true;
    if (e) openDetails(e, null);
  }

  // przycisk „Zapisy ↗” (null, gdy link jest niepoprawny)
  function registerLink(e) {
    const url = safeUrl(e.reg_url);
    if (!url) return null;
    const a = el("a", "btn primary", t().register + " ↗");
    a.href = url; a.target = "_blank"; a.rel = "noopener noreferrer";
    // statystyki (GoatCounter, bez cookies): ile osób przeszło do zapisów na to wydarzenie
    a.addEventListener("click", () => { if (window.goatcounter && window.goatcounter.count) window.goatcounter.count({ path: "zapisy/" + e.id, title: e.title || "", event: true }); });
    return a;
  }
  function registerActions(e) {
    const a = registerLink(e);
    if (!a) return null;
    const acts = el("div", "card-actions"); acts.appendChild(a);
    return acts;
  }

  // wiersz na liście admina i w „Moich wydarzeniach”; opis rozwija się w miejscu
  function eventRow(e, opts) {
    opts = opts || {};
    const row = el("article", "ev" + cancelClass(e));
    row.appendChild(dateBlock(e));
    const body = el("div", "ev-body");
    body.appendChild(eventTags(e, opts.status));
    body.appendChild(el("h3", "ev-title", e.title || ""));
    body.appendChild(eventMeta(e));
    const cn = cancelNote(e); if (cn) body.appendChild(cn);
    if (e.description) {
      const desc = el("p", "desc clamp", e.description);
      const more = btn("link more", t().more);
      more.hidden = true;
      more.addEventListener("click", () => { const open = desc.classList.toggle("open"); more.textContent = open ? t().less : t().more; });
      body.appendChild(desc); body.appendChild(more);
    }
    if (opts.status && e.status === "rejected" && e.rejection_reason) {
      const r = el("div", "reason-note");
      r.appendChild(el("strong", null, t().reasonLabel + ": "));
      r.appendChild(document.createTextNode(e.rejection_reason));
      body.appendChild(r);
    }
    const acts = el("div", "ev-actions");
    const reg = !opts.hideRegister && !isCancelled(e) && registerLink(e);
    if (reg) acts.appendChild(reg);
    (opts.actions || []).forEach((x) => acts.appendChild(x));
    body.appendChild(acts);
    if (opts.after) body.appendChild(opts.after);
    row.appendChild(body);
    return row;
  }

  // ------------------------------------------------------------------
  // Kalendarz
  // ------------------------------------------------------------------
  function renderChips() {
    const box = $("type-chips"); box.textContent = "";
    [["", t().allTypes]].concat(TYPES.map((k) => [k, t().types[k]])).forEach(([k, l]) => {
      const b = el("button", "chip" + (k ? " typed t-" + k : ""), l); b.type = "button";
      b.setAttribute("aria-pressed", String(state.filter.type === k));
      b.addEventListener("click", () => { state.filter.type = k; renderChips(); renderEvents(); });
      box.appendChild(b);
    });
  }
  // „W Polsce / Za granicą / Wszystko”: liczniki = nadchodzące; przełącznik widać dopiero, gdy jest coś za granicą
  const inWhere = (e, w) => w === "all" || (w === "abroad" ? isAbroad(e) : !isAbroad(e));
  function renderWhere() {
    const box = $("where-switch"); box.textContent = "";
    const today = todayISO(), up = state.events.filter((e) => (e.date_end || e.date_start) >= today);
    const nAbroad = up.filter(isAbroad).length, nPl = up.length - nAbroad;
    box.hidden = !state.events.some(isAbroad);
    if (box.hidden && state.filter.where === "abroad") state.filter.where = "pl";
    [["pl", t().wherePl, nPl], ["abroad", t().whereAbroad, nAbroad], ["all", t().whereAll, null]].forEach(([k, label, n]) => {
      const b = el("button", "seg", label); b.type = "button";
      if (n != null) b.appendChild(el("span", "seg-n", String(n)));
      b.setAttribute("aria-pressed", String(state.filter.where === k));
      b.addEventListener("click", () => {
        state.filter.where = k; state.filter.city = ""; state.filter.country = "";
        const q = new URLSearchParams(location.search);
        if (k === "pl") q.delete("where"); else q.set("where", k);
        q.delete("city");
        history.replaceState(null, "", location.pathname + (q.toString() ? "?" + q : "") + location.hash);
        renderWhere(); renderCityFilter(); renderEvents();
      });
      box.appendChild(b);
    });
  }
  function renderCityFilter() {
    const pool = state.events.filter((e) => inWhere(e, state.filter.where) && (!state.filter.country || countryOf(e) === state.filter.country));
    const cities = [...new Set(pool.map((e) => e.city).filter(Boolean))].sort((a, b) => a.localeCompare(b, "pl"));
    fillSelect($("f-city"), [["", t().allCities]].concat(cities.map((c) => [c, c])));
    if (state.filter.city) $("f-city").value = state.filter.city;
    // filtr kraju tylko przy „Za granicą” / „Wszystko”
    const cSel = $("f-country");
    const codes = [...new Set(state.events.filter((e) => inWhere(e, state.filter.where)).map(countryOf))]
      .sort((a, b) => countryName(a).localeCompare(countryName(b), loc()));
    cSel.hidden = state.filter.where === "pl" || codes.length < 2;
    fillSelect(cSel, [["", t().allCountries]].concat(codes.map((c) => [c, countryName(c)])));
    cSel.value = state.filter.country;
    // podpowiedzi w polu „Miasto” w formularzu: miejscowości, które już są w kalendarzu
    const hints = $("cities"); hints.textContent = "";
    cities.forEach((c) => { const o = el("option"); o.value = c; hints.appendChild(o); });
  }
  $("f-q").addEventListener("input", (e) => { state.filter.q = e.target.value.trim().toLowerCase(); renderEvents(); });
  $("f-city").addEventListener("change", (e) => { state.filter.city = e.target.value; renderEvents(); });
  $("f-country").addEventListener("change", (e) => { state.filter.country = e.target.value; state.filter.city = ""; renderCityFilter(); renderEvents(); });
  $("f-level").addEventListener("change", (e) => { state.filter.level = e.target.value; renderEvents(); });
  $("f-disc").addEventListener("change", (e) => { state.filter.disc = e.target.value; renderEvents(); });
  $("f-aud").addEventListener("change", (e) => { state.filter.aud = e.target.value; renderEvents(); });
  $("f-past").addEventListener("change", (e) => { state.filter.past = e.target.checked; renderEvents(); });

  // ---------------- wyszukiwanie miejscowości (OpenStreetMap / Nominatim) ----------------
  // Współrzędne zapisujemy przy wydarzeniu (kolumny lat/lng). OSM pytamy tylko przy dodawaniu
  // wydarzenia w formularzu i w panelu admina (uzupełnianie starych wpisów), nigdy u odwiedzających.
  const NOMINATIM = "https://nominatim.openstreetmap.org/search?format=json&limit=1&accept-language=pl&countrycodes=";
  const cityKey = (c) => (c || "").toLowerCase().trim().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/ł/g, "l").replace(/\s+/g, " ");
  const placeLabel = (s) => (s || "").split(", ").filter((x) => x !== "Polska").slice(0, 3).join(", ");
  const geoMemo = new Map(); // miejscowość → wynik (na czas wizyty)
  // { lat, lng, label } | null (nie znaleziono) | undefined (błąd sieci, spróbujemy później)
  function geocodeCity(city, country) {
    const cc = (country || "PL").toLowerCase();
    const k = cc + ":" + cityKey(city);
    if (!cityKey(city)) return Promise.resolve(null);
    if (!geoMemo.has(k)) {
      const p = fetch(NOMINATIM + cc + "&q=" + encodeURIComponent(city.trim()))
        .then((r) => r.json())
        .then((j) => {
          const hit = Array.isArray(j) && j[0];
          return hit ? { lat: Number(hit.lat), lng: Number(hit.lon), label: placeLabel(hit.display_name) } : null;
        })
        .catch(() => { geoMemo.delete(k); return undefined; });
      geoMemo.set(k, p);
    }
    return geoMemo.get(k);
  }
  const withTimeout = (p, ms) => Promise.race([p, new Promise((res) => setTimeout(() => res(undefined), ms))]);

  // panel admina: jednorazowo uzupełnia pinezki wydarzeniom, które ich nie mają
  // (stare wpisy sprzed tej zmiany, wpisy dodane w SQL Editorze, wyszukiwanie, które się nie udało)
  let backfillDone = false;
  async function backfillCoords() {
    if (backfillDone || !state.isAdmin) return;
    backfillDone = true;
    const missing = state.events.concat(state.pending).filter((e) => e.lat == null && e.city);
    let changed = false;
    for (const e of missing) {
      const cached = geoMemo.has(cityKey(e.city));
      const hit = await geocodeCity(e.city, countryOf(e));
      if (hit) {
        const { error } = await state.sb.from("events").update({ lat: hit.lat, lng: hit.lng }).eq("id", e.id);
        if (error) console.error(error); else { e.lat = hit.lat; e.lng = hit.lng; changed = true; }
      }
      if (!cached) await new Promise((res) => setTimeout(res, 1100)); // limit OSM: 1 zapytanie na sekundę
    }
    if (changed && state.mode === "map") renderEvents();
  }

  // najpierw data startu, przy tej samej dacie krótsze wydarzenie wcześniej, potem alfabetycznie
  function byDate(a, b) {
    return a.date_start.localeCompare(b.date_start)
      || (a.date_end || a.date_start).localeCompare(b.date_end || b.date_start)
      || (a.title || "").localeCompare(b.title || "", "pl");
  }
  function filteredEvents(opts) {
    const f = state.filter, today = todayISO();
    // widok miesiąca pokazuje wszystko; lista i mapa: nadchodzące albo (po zaznaczeniu) tylko minione
    const all = opts && opts.keepPast, onlyPast = f.past && !all;
    const out = state.events.filter((e) => {
      const last = e.date_end || e.date_start;
      if (!all && (onlyPast ? last >= today : last < today)) return false;
      if (!f.city && !inWhere(e, f.where)) return false;
      if (f.country && countryOf(e) !== f.country) return false;
      if (f.type && e.type !== f.type) return false;
      if (f.city && e.city !== f.city) return false;
      if (f.level && !(e.level === f.level || e.level === "all")) return false;
      if (f.disc && !discsOf(e).includes(f.disc)) return false;
      // „tylko dla dzieci” = oznaczone dla dzieci; „bez wydarzeń dla dzieci” = wszystko poza nimi
      if (f.aud === "kids" && e.audience !== "kids") return false;
      if (f.aud === "adults" && e.audience === "kids") return false;
      if (f.with && !peopleOf(e).some((p) => slugify(p) === slugify(f.with))) return false;
      if (f.q && !((e.title || "") + " " + (e.organizer || "") + " " + (e.city || "") + " " + (isAbroad(e) ? countryName(countryOf(e)) : "") + " " + peopleOf(e).join(" ")).toLowerCase().includes(f.q)) return false;
      return true;
    }).sort(byDate);
    return onlyPast ? out.reverse() : out;   // minione: od najświeższych
  }

  // licznik do startu: „za 12 dni”, „jutro”, „dziś”, „trwa”; soon = ostatni tydzień (wyróżniony kolorem)
  function countdown(e) {
    const day = (iso) => { const [y, m, d] = iso.split("-").map(Number); return Date.UTC(y, m - 1, d) / 864e5; };
    const now = day(todayISO()), start = day(e.date_start), end = day(e.date_end || e.date_start);
    const n = start - now;
    if (end < now) return { text: t().cdPast };
    if (n < 0) return { text: t().cdOn, soon: true };
    if (n === 0) return { text: t().cdToday, soon: true };
    if (n === 1) return { text: t().cdTomorrow, soon: true };
    return { text: t().cdIn(n), soon: n <= 7 };
  }

  // kafelek w kalendarzu; dotknięcie w dowolnym miejscu otwiera okienko ze szczegółami
  function eventCard(e) {
    const card = el("article", "ev-card clickable" + typeClass(e) + cancelClass(e));
    const top = el("div", "card-top");
    top.appendChild(dateChip(e));
    const cd = isCancelled(e) ? { text: t().cancelled } : countdown(e);
    top.appendChild(el("span", "countdown" + (cd.soon ? " soon" : ""), cd.text));
    card.appendChild(top);
    card.appendChild(eventTags(e));
    card.appendChild(el("h3", "ev-title", e.title || ""));
    card.appendChild(whoLine(e, true));
    card.appendChild(eventMeta(e));
    const cn = cancelNote(e); if (cn) card.appendChild(cn);
    if (e.description) {
      card.appendChild(el("p", "desc clamp", e.description));
      const more = btn("link more", t().more); more.hidden = true; // setupClamps pokaże, gdy opis się nie mieści
      more.setAttribute("aria-haspopup", "dialog");
      more.addEventListener("click", () => openDetails(e, card));
      card.appendChild(more);
    }
    const acts = !isCancelled(e) && registerActions(e); if (acts) card.appendChild(acts);
    card.addEventListener("click", (ev) => {
      if (ev.target.closest("a, button")) return;           // „Zapisy” i „Więcej” działają po swojemu
      const sel = window.getSelection && window.getSelection();
      if (sel && String(sel).trim()) return;                 // zaznaczanie tekstu nie otwiera okienka
      openDetails(e, card);
    });
    return card;
  }

  // ---------------- okienko ze szczegółami ----------------
  const CLOSE_ICON = '<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" fill="none"/></svg>';
  let detailsDlg = null;
  function openDetails(e, card) {
    if (!detailsDlg) {
      detailsDlg = el("dialog", "details");
      detailsDlg.addEventListener("click", (ev) => { if (ev.target === detailsDlg) detailsDlg.close(); }); // klik w tło
      detailsDlg.addEventListener("close", () => {
        document.body.classList.remove("no-scroll");
        if (detailsDlg._back) detailsDlg._back.focus();
        // po zamknięciu adres wraca do zwykłego kalendarza (bez ?e=)
        if (new URLSearchParams(location.search).has("e")) history.replaceState(null, "", location.pathname + location.hash);
      });
      document.body.appendChild(detailsDlg);
    }
    const dlg = detailsDlg; dlg.textContent = "";
    dlg.className = "details" + typeClass(e) + cancelClass(e);
    dlg.setAttribute("aria-labelledby", "details-title");
    const inner = el("div", "details-inner");
    const head = el("div", "card-top");
    head.appendChild(dateChip(e));
    const x = btn("ghost details-close", null, () => dlg.close());
    x.setAttribute("aria-label", t().close); x.innerHTML = CLOSE_ICON;
    head.appendChild(x);
    inner.appendChild(head);
    inner.appendChild(eventTags(e));
    const h = el("h2", "ev-title", e.title || ""); h.id = "details-title"; inner.appendChild(h);
    const who = whoLine(e); if (who) inner.appendChild(who);
    inner.appendChild(eventMeta(e));
    const cn = cancelNote(e); if (cn) inner.appendChild(cn);
    if (e.description) inner.appendChild(el("p", "desc", e.description));
    const acts = (!isCancelled(e) && registerActions(e)) || el("div", "card-actions");
    acts.appendChild(shareButton(e));
    inner.appendChild(acts);
    dlg.appendChild(inner);
    // adres w pasku = link do tego wydarzenia (można go skopiować albo udostępnić)
    const param = eventParam(e);
    if (new URLSearchParams(location.search).get("e") !== param) {
      history.replaceState(null, "", location.pathname + "?e=" + param + location.hash);
      if (window.goatcounter && window.goatcounter.count) window.goatcounter.count({ path: "/calendar/?e=" + param, title: e.title || "" });
    }
    // po zamknięciu fokus wraca na kafelek (ważne przy nawigacji klawiaturą)
    dlg._back = card && (card.tagName === "BUTTON" ? card : (card.querySelector(".more:not([hidden])") || card.querySelector(".card-actions a")));
    document.body.classList.add("no-scroll");
    dlg.showModal();
    inner.scrollTop = 0; x.focus();
  }

  // ---------------- mapa ----------------
  let leafletPromise = null, map = null, markerLayer = null;
  function loadLeaflet() {
    if (window.L) return Promise.resolve(window.L);
    if (leafletPromise) return leafletPromise;
    leafletPromise = new Promise((resolve, reject) => {
      const css = document.createElement("link");
      css.rel = "stylesheet"; css.href = "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css";
      document.head.appendChild(css);
      const js = document.createElement("script");
      js.src = "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js";
      js.onload = () => resolve(window.L);
      js.onerror = () => { leafletPromise = null; reject(new Error("leaflet")); };
      document.head.appendChild(js);
    });
    return leafletPromise;
  }
  // dymek pinezki: miasto i małe kafelki wydarzeń; kliknięcie otwiera okienko ze szczegółami
  function mapPopup(g) {
    const pop = el("div", "pop");
    const head = el("div", "pop-head");
    head.appendChild(el("strong", "pop-city", g.name));
    head.appendChild(el("span", "pop-count", t().eventsCount(g.events.length)));
    pop.appendChild(head);
    const list = el("div", "pop-list");
    g.events.forEach((e) => list.appendChild(eventMiniRow(e, e.venue)));
    pop.appendChild(list);
    return pop;
  }
  // mały wiersz: data i kategoria, tytuł, miejsce i cena; kliknięcie otwiera okienko ze szczegółami
  function eventMiniRow(e, place) {
    const row = el("button", "pop-row" + typeClass(e) + cancelClass(e)); row.type = "button";
    const top = el("span", "pop-top");
    top.appendChild(el("span", "pop-date", dateRangeText(e)));
    if (t().types[e.type]) top.appendChild(el("span", "pop-type", t().types[e.type]));
    if (isCancelled(e)) top.appendChild(el("span", "pop-type cancelled", t().cancelled));
    row.appendChild(top);
    row.appendChild(el("span", "pop-title", e.title || ""));
    const bits = [place, priceText(e) || (e.is_free ? t().free : null)].filter(Boolean);
    if (bits.length) row.appendChild(el("span", "pop-meta", bits.join(" · ")));
    row.addEventListener("click", () => openDetails(e, row));
    return row;
  }

  // ---------------- widok miesiąca ----------------
  const isoOf = (y, m, d) => y + "-" + String(m + 1).padStart(2, "0") + "-" + String(d).padStart(2, "0");
  const cal = { y: new Date().getFullYear(), m: new Date().getMonth(), sel: null };
  function renderMonth(items, box) {
    const today = todayISO();
    const first = isoOf(cal.y, cal.m, 1);
    const days = new Date(cal.y, cal.m + 1, 0).getDate();
    const last = isoOf(cal.y, cal.m, days);
    // wydarzenia każdego dnia miesiąca (kilkudniowe zaznaczają każdy swój dzień)
    const byDay = {};
    items.forEach((e) => {
      const s = e.date_start, end = e.date_end || e.date_start;
      if (end < first || s > last) return;
      for (let d = 1; d <= days; d++) {
        const iso = isoOf(cal.y, cal.m, d);
        if (iso >= s && iso <= end) (byDay[iso] = byDay[iso] || []).push(e);
      }
    });
    if (!cal.sel || cal.sel < first || cal.sel > last || !byDay[cal.sel]) {
      cal.sel = byDay[today] ? today : (Object.keys(byDay).sort()[0] || null);
    }

    const wrap = el("div", "cal");
    const head = el("div", "cal-head");
    const move = (delta) => { const d = new Date(cal.y, cal.m + delta, 1); cal.y = d.getFullYear(); cal.m = d.getMonth(); cal.sel = null; renderEvents(); };
    // strzałka jako SVG, żeby była idealnie na środku kółka (znaki ‹ › siedzą krzywo w czcionce)
    const chevron = (d) => '<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true"><path d="' + d + '" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/></svg>';
    const prev = btn("ghost cal-nav", "", () => move(-1)); prev.innerHTML = chevron("M15 5l-7 7 7 7"); prev.setAttribute("aria-label", t().calPrev);
    const next = btn("ghost cal-nav", "", () => move(1)); next.innerHTML = chevron("M9 5l7 7-7 7"); next.setAttribute("aria-label", t().calNext);
    const title = el("h3", "cal-title", fmt({ month: "long", year: "numeric" }, first));
    title.setAttribute("aria-live", "polite");
    // trzy kolumny: [‹] [tytuł na środku] [Dziś ›] — tytuł zawsze w środku, strzałki przy krawędziach
    const left = el("div", "cal-side"), right = el("div", "cal-side end");
    left.appendChild(prev);
    const now = new Date();
    if (cal.y !== now.getFullYear() || cal.m !== now.getMonth()) {
      right.appendChild(btn("link cal-today", t().calToday, () => { cal.y = now.getFullYear(); cal.m = now.getMonth(); cal.sel = null; renderEvents(); }));
    }
    right.appendChild(next);
    head.appendChild(left); head.appendChild(title); head.appendChild(right);
    wrap.appendChild(head);

    const grid = el("div", "cal-grid");
    grid.setAttribute("role", "grid");
    // nagłówki dni tygodnia, od poniedziałku (5–11.01.2026 to poniedziałek–niedziela)
    for (let i = 0; i < 7; i++) grid.appendChild(el("span", "cal-wd", fmt({ weekday: "short" }, isoOf(2026, 0, 5 + i))));
    const offset = (new Date(cal.y, cal.m, 1).getDay() + 6) % 7;
    for (let i = 0; i < offset; i++) grid.appendChild(el("span", "cal-blank"));
    for (let d = 1; d <= days; d++) {
      const iso = isoOf(cal.y, cal.m, d), evs = byDay[iso] || [];
      const cell = el("button", "cal-day" + (evs.length ? " has" : "") + (iso === today ? " today" : "") + (iso < today ? " past" : ""));
      cell.type = "button";
      cell.disabled = !evs.length;
      cell.setAttribute("aria-pressed", String(iso === cal.sel));
      cell.setAttribute("aria-label", fmt({ weekday: "long", day: "numeric", month: "long" }, iso) + (evs.length ? ": " + t().eventsCount(evs.length) : ""));
      cell.appendChild(el("span", "cal-num", String(d)));
      if (evs.length) {
        const dots = el("span", "cal-dots");
        evs.slice(0, 3).forEach((e) => dots.appendChild(el("span", "cal-dot" + typeClass(e))));
        if (evs.length > 3) dots.appendChild(el("span", "cal-more", "+" + (evs.length - 3)));
        cell.appendChild(dots);
        cell.addEventListener("click", () => { cal.sel = iso; renderEvents(); });
      }
      grid.appendChild(cell);
    }
    wrap.appendChild(grid);

    const day = el("div", "cal-daylist");
    if (!Object.keys(byDay).length) day.appendChild(el("p", "small", t().calEmpty));
    else if (cal.sel) {
      day.appendChild(el("h4", "cal-dayhead", fmt({ weekday: "long", day: "numeric", month: "long" }, cal.sel)));
      const list = el("div", "pop-list");
      byDay[cal.sel].forEach((e) => list.appendChild(eventMiniRow(e, [placeOf(e), e.venue].filter(Boolean).join(", "))));
      day.appendChild(list);
    }
    wrap.appendChild(day);
    box.appendChild(wrap);
  }

  async function renderMap(items) {
    const box = $("event-map"), note = $("map-note");
    note.textContent = "";
    let L;
    try { L = await loadLeaflet(); }
    catch (err) { note.appendChild(el("div", "notice bad", t().mapError)); return; }
    if (state.mode !== "map") return;
    if (!map) {
      map = L.map(box, { scrollWheelZoom: false }).setView([52.0, 19.2], 6);
      L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", { maxZoom: 18, attribution: t().mapAttribution }).addTo(map);
      markerLayer = L.layerGroup().addTo(map);
    }
    setTimeout(() => map.invalidateSize(), 0);
    markerLayer.clearLayers();
    if (!items.length) note.appendChild(el("p", "small", t().noMatch));
    const groups = new Map(), unknown = [];
    items.forEach((e) => {
      if (e.lat == null || e.lng == null) { unknown.push(e); return; }
      const k = countryOf(e) + ":" + cityKey(e.city);
      if (!groups.has(k)) groups.set(k, { name: placeOf(e), coords: [e.lat, e.lng], events: [] });
      groups.get(k).events.push(e);
    });
    const pts = [];
    groups.forEach((g) => {
      const n = g.events.length;
      const icon = L.divIcon({ className: "pin", html: "<span>" + n + "</span>", iconSize: [34, 34], iconAnchor: [17, 17] });
      const m = L.marker(g.coords, { icon, title: g.name });
      m.bindPopup(mapPopup(g), { maxWidth: 320, minWidth: 260, className: "ae-popup" });
      markerLayer.addLayer(m); pts.push(g.coords);
    });
    if (pts.length === 1) map.setView(pts[0], 10);
    else if (pts.length > 1) map.fitBounds(pts, { padding: [40, 40], maxZoom: 10 });
    if (unknown.length) {
      const p = el("p", "small");
      p.appendChild(document.createTextNode(t().mapNoPin + " "));
      p.appendChild(document.createTextNode(unknown.map((e) => e.title + " (" + e.city + ")").join(", ")));
      note.appendChild(p);
    }
  }

  function renderModeSwitch() {
    const box = $("mode-switch"); if (!box) return;
    box.textContent = "";
    [["list", t().modeList], ["month", t().modeMonth], ["map", t().modeMap]].forEach(([k, l]) => {
      const b = el("button", "seg", l); b.type = "button";
      b.setAttribute("aria-pressed", String(state.mode === k));
      b.addEventListener("click", () => { if (state.mode === k) return; state.mode = k; store.set("ae-mode", k); renderModeSwitch(); renderEvents(); });
      box.appendChild(b);
    });
  }

  function renderEvents() {
    const list = $("event-list"); list.textContent = ""; list.hidden = false;
    renderWithBar();
    $("map-note").textContent = "";
    if (state.mode !== "map" || !state.events.length) $("map-wrap").hidden = true;
    if (!state.sb) { list.appendChild(el("div", "notice bad", t().configMissing)); return; }
    if (state.eventsError) { list.appendChild(el("div", "notice bad", t().loadError)); return; }
    if (!state.eventsLoaded) { list.appendChild(el("p", "small", t().loading)); return; }
    if (!state.events.length) {
      const box = el("div", "empty");
      box.appendChild(el("h3", null, t().emptyTitle));
      box.appendChild(el("p", null, t().emptyText));
      const a = el("a", "btn primary", t().emptyCta); a.href = "#add";
      box.appendChild(a); list.appendChild(box); return;
    }
    const items = filteredEvents();
    const isMap = state.mode === "map";
    $("map-wrap").hidden = !isMap;
    list.hidden = isMap;
    if (state.mode === "month") { renderMonth(filteredEvents({ keepPast: true }), list); return; }
    if (!items.length && !isMap) { list.appendChild(el("p", "small", state.filter.past ? t().noMatchPast : t().noMatch)); return; }
    if (isMap) { renderMap(items); return; }
    let curMonth = "", grid = null;
    items.forEach((e) => {
      const m = e.date_start.slice(0, 7);
      if (m !== curMonth) {
        curMonth = m;
        list.appendChild(el("div", "month", fmt({ month: "long", year: "numeric" }, e.date_start)));
        grid = el("div", "grid"); list.appendChild(grid);
      }
      grid.appendChild(eventCard(e));
    });
    setupClamps(list);
  }

  // ------------------------------------------------------------------
  // Formularz (dodaj / popraw)
  // ------------------------------------------------------------------
  const FIELDS = [
    ["i-title", "title"], ["i-type", "type"], ["i-level", "level"], ["i-aud", "audience"], ["i-org", "organizer"],
    ["i-start", "date_start"], ["i-end", "date_end"], ["i-city", "city"], ["i-venue", "venue"],
    ["i-deadline", "reg_deadline"], ["i-url", "reg_url"], ["i-desc", "description"],
  ];
  function resetForm() {
    $("event-form").reset();
    renderDiscChecks([]);
    renderLevelChips();
    $("i-aud").value = "all";
    $("i-country").value = "PL"; $("i-currency").value = "PLN";
    $("i-price").disabled = false;
    $("form-msg").textContent = "";
    formGeo = null; $("geo-note").textContent = "";
  }
  function startEdit(e) {
    state.editing = e;
    resetForm();
    FIELDS.forEach(([id, k]) => { $(id).value = e[k] == null ? "" : e[k]; });
    $("i-who").value = peopleOf(e).join(", ");
    if (!$("i-aud").value) $("i-aud").value = "all";
    if (e.date_end === e.date_start) $("i-end").value = "";
    renderDiscChecks(discsOf(e));
    renderLevelChips();
    fillVenueHints();
    $("i-country").value = countryOf(e); $("i-currency").value = e.currency || "PLN";
    if (e.lat != null) { formGeo = { city: e.city, country: countryOf(e), lat: e.lat, lng: e.lng }; $("geo-note").className = "hint geo-ok"; $("geo-note").textContent = t().geoFound + " " + e.city; }
    $("i-free").checked = !!e.is_free;
    $("i-price").disabled = !!e.is_free;
    $("i-price").value = e.price_pln == null ? "" : e.price_pln;
    location.hash = "#add";
    setView("add");
    window.scrollTo(0, 0);
  }
  // pinezka: po wpisaniu miejscowości szukamy jej raz w OSM i pokazujemy, co znaleźliśmy
  let formGeo = null; // { city, lat, lng } dla miejscowości wpisanej w formularzu
  async function lookupFormCity() {
    const input = $("i-city"), note = $("geo-note");
    const city = input.value.trim(), country = $("i-country").value || "PL";
    if (!city) { formGeo = null; note.textContent = ""; return; }
    if (formGeo && formGeo.city === city && formGeo.country === country) return;
    note.className = "hint"; note.textContent = t().geoSearching;
    const hit = await withTimeout(geocodeCity(city, country), 6000);
    if (input.value.trim() !== city || ($("i-country").value || "PL") !== country) return; // w międzyczasie coś zmieniono
    formGeo = { city, country, lat: hit ? hit.lat : null, lng: hit ? hit.lng : null };
    note.className = "hint " + (hit ? "geo-ok" : "geo-miss");
    note.textContent = hit ? t().geoFound + " " + hit.label : (hit === null ? t().geoNotFound : "");
  }
  $("i-city").addEventListener("change", lookupFormCity);
  // zmiana kraju: podpowiadamy walutę i szukamy miejscowości jeszcze raz, już w tym kraju
  $("i-country").addEventListener("change", (e) => { $("i-currency").value = CURRENCY_OF[e.target.value] || "EUR"; lookupFormCity(); });
  $("i-city").addEventListener("input", fillVenueHints);
  $("i-city").addEventListener("change", fillVenueHints);

  $("i-free").addEventListener("change", (e) => { $("i-price").disabled = e.target.checked; if (e.target.checked) $("i-price").value = ""; });

  // link do zapisów: od razu „https://”, a adres bez protokołu sam dostaje „https://”
  function normalizeUrl(v) {
    v = (v || "").trim().replace(/^(?:https?:\/\/)+(https?:\/\/)/i, "$1");
    if (!v || /^https?:\/\/$/i.test(v)) return "";
    if (!/^[a-z][a-z0-9+.-]*:\/\//i.test(v)) v = "https://" + v.replace(/^\/+/, "");
    return v;
  }
  const urlInput = $("i-url");
  urlInput.addEventListener("focus", () => { if (!urlInput.value.trim()) urlInput.value = "https://"; });
  urlInput.addEventListener("blur", () => { urlInput.value = normalizeUrl(urlInput.value); });
  urlInput.addEventListener("paste", (e) => {
    const txt = (e.clipboardData && e.clipboardData.getData("text")) || "";
    if (/^https?:\/\//i.test(txt.trim()) && /^https?:\/\/$/i.test(urlInput.value.trim())) { e.preventDefault(); urlInput.value = txt.trim(); }
  });
  $("cancel-edit").addEventListener("click", () => { state.editing = null; resetForm(); location.hash = state.isAdmin ? "#admin" : "#mine"; });

  // potwierdzone studio poprawia swoje opublikowane wydarzenie u siebie: zmiany widać od razu (SQL 104)
  function editsLive(e) {
    const st = e && e.status === "approved" && e.studio_id && state.studioById[e.studio_id];
    return !!(st && st.verified && state.user && st.created_by === state.user.id && e.created_by === state.user.id);
  }

  function renderForm() {
    const loginBox = $("add-login"); loginBox.textContent = "";
    const form = $("event-form");
    if (!state.sb) { loginBox.appendChild(el("div", "notice bad", t().configMissing)); form.hidden = true; return; }
    if (!state.user) { loginBox.appendChild(loginCard("loginTextAdd")); form.hidden = true; return; }
    form.hidden = false;
    const editing = !!state.editing;
    $("form-title").textContent = editing ? t().formEditTitle : t().formAddTitle;
    $("form-intro").textContent = state.isAdmin ? t().formAdminIntro : (editing ? (editsLive(state.editing) ? t().formEditIntroLive : t().formEditIntro) : t().formIntro);
    $("submit-btn").textContent = state.isAdmin ? (editing ? t().submitEdit : t().submitAdmin) : (editing ? t().submitEdit : t().submitNew);
    $("cancel-edit").hidden = !editing;
  }

  $("event-form").addEventListener("submit", async (ev) => {
    ev.preventDefault();
    const msg = $("form-msg"); msg.textContent = "";
    const say = (k, txt) => msg.appendChild(el("div", "notice " + k, txt));
    const v = (id) => $(id).value.trim();
    const data = {};
    $("i-url").value = normalizeUrl($("i-url").value);
    await lookupFormCity(); // gdyby ktoś wysłał formularz, nie wychodząc z pola „Miasto”
    FIELDS.forEach(([id, k]) => { data[k] = v(id) || null; });
    data.instructors = parsePeople($("i-who").value);
    data.studio_id = matchStudio(data.venue, data.city);
    data.country = $("i-country").value || "PL";
    data.currency = $("i-currency").value || "PLN";
    const geo = formGeo && formGeo.city === data.city && formGeo.country === data.country ? formGeo : null; // bez pinezki uzupełni ją panel admina
    data.lat = geo ? geo.lat : null;
    data.lng = geo ? geo.lng : null;
    if (!AUDIENCES.includes(data.audience)) data.audience = "all";
    data.disciplines = selectedDiscs();
    data.discipline = data.disciplines.length === 1 ? data.disciplines[0] : (data.disciplines.length > 1 ? "mixed" : null);
    data.is_free = $("i-free").checked;
    data.price_pln = data.is_free || v("i-price") === "" ? null : Math.max(0, Math.round(Number(v("i-price"))));
    const missing = [];
    if (!data.title) missing.push(t().fTitle);
    if (!data.type) missing.push(t().fType);
    if (!data.level) missing.push(t().fLevel);
    if (!data.date_start) missing.push(t().fStart);
    if (!data.city) missing.push(t().fCity);
    if (!data.reg_url) missing.push(t().fUrl);
    if (missing.length) { say("bad", t().errRequired + missing.join(", ")); return; }
    if (!safeUrl(data.reg_url)) { say("bad", t().errUrl); return; }
    if (!data.date_end) data.date_end = data.date_start;
    if (data.date_end < data.date_start) { say("bad", t().errDates); return; }

    const submit = $("submit-btn"); submit.disabled = true;
    let res;
    if (state.editing) {
      res = await state.sb.from("events").update(data).eq("id", state.editing.id).select("status").single();
    } else {
      if (state.isAdmin) data.status = "approved";
      res = await state.sb.from("events").insert(data);
    }
    submit.disabled = false;
    if (res.error) {
      console.error(res.error);
      say("bad", res.error.code === "P0001" ? res.error.message : t().errSave);
      return;
    }
    const doneMsg = state.isAdmin ? t().published : (state.editing ? (res.data && res.data.status === "approved" ? t().savedLive : t().saved) : t().sent);
    state.editing = null; resetForm();
    await Promise.all([loadEvents(), loadMine(), loadPending()]);
    location.hash = state.isAdmin ? "#events" : "#mine";
    notice("ok", doneMsg);
  });

  // ------------------------------------------------------------------
  // Moje wydarzenia
  // ------------------------------------------------------------------
  function confirmButton(label, confirmLabel, action) {
    const b = btn("ghost", label);
    let armed = false;
    b.addEventListener("click", async () => {
      if (!armed) { armed = true; b.textContent = confirmLabel; b.className = "btn bad"; return; }
      b.disabled = true; await action(); b.disabled = false;
    });
    return b;
  }
  // „Odwołaj” (z opcjonalną notką) / „Przywróć”: autor albo admin, wydarzenie zostaje opublikowane
  function cancelUI(e) {
    const wrap = el("div", "reason"); wrap.hidden = true;
    if (isCancelled(e)) {
      const undo = confirmButton(t().uncancelBtn, t().uncancelConfirm, () => setCancelled(e, false));
      return { open: undo, wrap };
    }
    const ta = el("textarea"); ta.rows = 2; ta.maxLength = 300; ta.placeholder = t().cancelNotePh;
    const send = btn("bad", t().cancelConfirm, async () => { send.disabled = true; await setCancelled(e, true, ta.value); send.disabled = false; });
    wrap.appendChild(ta); wrap.appendChild(send);
    const open = btn("ghost", t().cancelBtn, () => { wrap.hidden = !wrap.hidden; if (!wrap.hidden) ta.focus(); });
    return { open, wrap };
  }
  async function setCancelled(e, on, note) {
    const { data, error } = await state.sb.rpc("set_event_cancelled", { eid: e.id, cancelled: on, note: (note || "").trim() || null });
    if (error || data !== "ok") { console.error(error || data); notice("bad", t().errSave); return; }
    await Promise.all([loadEvents(), loadMine(), state.isAdmin ? loadPending() : null]);
    notice("ok", on ? t().cancelDone : t().uncancelDone);
  }
  function renderMine() {
    const loginBox = $("mine-login"); loginBox.textContent = "";
    const list = $("mine-list"); list.textContent = "";
    if (!state.sb) return;
    if (!state.user) { loginBox.appendChild(loginCard("loginTextMine")); return; }
    if (!state.mine.length) {
      const box = el("div", "empty");
      box.appendChild(el("p", null, t().mineEmpty));
      const a = el("a", "btn primary", t().emptyCta); a.href = "#add"; box.appendChild(a);
      list.appendChild(box); return;
    }
    state.mine.forEach((e) => {
      const edit = btn("ghost", t().edit, () => startEdit(e));
      const del = confirmButton(t().del, t().confirmDel, async () => {
        const { error } = await state.sb.from("events").delete().eq("id", e.id);
        if (error) { console.error(error); notice("bad", t().errSave); return; }
        await Promise.all([loadEvents(), loadMine()]);
        notice("ok", t().deleted);
      });
      const c = e.status === "approved" ? cancelUI(e) : null;
      list.appendChild(eventRow(e, { status: true, hideRegister: true, actions: c ? [edit, c.open, del] : [edit, del], after: c && c.wrap }));
    });
    setupClamps(list);
  }

  // ------------------------------------------------------------------
  // Panel admina
  // ------------------------------------------------------------------
  function decisionUI(e, rejectLabel) {
    const wrap = el("div", "reason"); wrap.hidden = true;
    const ta = el("textarea"); ta.rows = 2; ta.maxLength = 500; ta.placeholder = t().reasonPh; ta.id = "reason-" + e.id;
    const send = btn("bad", t().confirmReject);
    const err = el("div");
    wrap.appendChild(ta); wrap.appendChild(send); wrap.appendChild(err);
    send.addEventListener("click", async () => {
      err.textContent = "";
      const reason = ta.value.trim();
      if (!reason) { err.appendChild(el("div", "notice bad", t().needReason)); return; }
      send.disabled = true;
      await decide(e, "rejected", reason);
      send.disabled = false;
    });
    const open = btn("bad", rejectLabel, () => { wrap.hidden = !wrap.hidden; if (!wrap.hidden) ta.focus(); });
    return { open, wrap };
  }
  async function decide(e, status, reason) {
    const patch = { status };
    patch.rejection_reason = status === "rejected" ? reason : null;
    const { error } = await state.sb.from("events").update(patch).eq("id", e.id);
    if (error) { console.error(error); notice("bad", t().errSave); return; }
    await Promise.all([loadEvents(), loadPending(), loadMine()]);
    notice("ok", t().decided);
  }
  // znacznik „Zgłoszone … · poprawione …” na górze wiersza w panelu admina
  function submittedStamp(e) {
    const f = (d) => new Intl.DateTimeFormat(loc(), { dateStyle: "medium", timeStyle: "short" }).format(new Date(d));
    const edited = e.updated_at && e.created_at && new Date(e.updated_at) - new Date(e.created_at) > 60000;
    return el("p", "stamp", t().submitted + " " + f(e.created_at) + (edited ? " · " + t().editedAt + " " + f(e.updated_at) : ""));
  }
  const newestFirst = (a, b) => new Date(b.updated_at || b.created_at) - new Date(a.updated_at || a.created_at);
  let adminTab = "review", adminQ = "";
  $("admin-q").addEventListener("input", (ev) => { adminQ = ev.target.value.trim().toLowerCase(); renderAdmin(); });

  function renderAdmin() {
    $("tab-admin").hidden = !state.isAdmin;
    const cnt = $("pending-count"); cnt.hidden = !state.pending.length; cnt.textContent = String(state.pending.length);
    const list = $("admin-list"); list.textContent = "";
    const pub = $("admin-published"); pub.textContent = "";
    const settings = $("admin-settings"); settings.textContent = "";
    const tabs = $("admin-tabs"); tabs.textContent = "";
    tabs.hidden = !state.isAdmin;
    $("admin-intro").hidden = true; $("admin-pub-box").hidden = true; settings.hidden = true; list.hidden = false;
    if (!state.isAdmin) {
      if (!state.sb) return;
      if (!state.authReady) list.appendChild(el("p", "small", t().loading));
      else if (!state.user) list.appendChild(loginCard("loginTextAdmin"));
      return;
    }
    // zakładki: Do sprawdzenia / Opublikowane / Konto
    [["review", t().adminTabReview, state.pending.length], ["published", t().adminTabPublished, state.events.length], ["settings", t().adminTabSettings, 0]].forEach(([k, label, n]) => {
      const b = el("button", null, label); b.type = "button"; b.setAttribute("role", "tab");
      b.setAttribute("aria-selected", String(adminTab === k));
      if (n) { const c = el("span", "count" + (k === "review" ? " hot" : ""), String(n)); b.appendChild(document.createTextNode(" ")); b.appendChild(c); }
      b.addEventListener("click", () => { adminTab = k; renderAdmin(); });
      tabs.appendChild(b);
    });

    if (adminTab === "review") {
      $("admin-intro").hidden = false;
      $("admin-intro").textContent = t().adminIntro + " " + t().adminReviewHint;
      if (!state.pending.length) list.appendChild(el("p", "small", t().adminEmpty));
      state.pending.slice().sort(newestFirst).forEach((e) => {
        const ok = btn("ok", t().approve, async () => { ok.disabled = true; await decide(e, "approved"); });
        const { open, wrap } = decisionUI(e, t().reject);
        const edit = btn("ghost", t().edit, () => startEdit(e));
        const row = eventRow(e, { actions: [ok, open, edit], after: wrap });
        row.querySelector(".ev-body").prepend(submittedStamp(e));
        list.appendChild(row);
      });
    } else if (adminTab === "published") {
      list.hidden = true;
      $("admin-pub-box").hidden = false;
      pub.appendChild(el("p", "small", t().adminPubHint));
      const q = adminQ;
      const items = state.events.filter((e) => !q || [e.title, e.city, e.organizer, e.venue].filter(Boolean).join(" ").toLowerCase().includes(q));
      if (!items.length) pub.appendChild(el("p", "small", t().adminEmpty));
      items.slice().sort(newestFirst).forEach((e) => {
        const { open, wrap } = decisionUI(e, t().unpublish);
        const edit = btn("ghost", t().edit, () => startEdit(e));
        const c = cancelUI(e);
        const after = el("div"); after.appendChild(wrap); after.appendChild(c.wrap);
        const row = eventRow(e, { hideRegister: true, actions: [edit, c.open, open], after });
        row.querySelector(".ev-body").prepend(submittedStamp(e));
        pub.appendChild(row);
      });
    } else {
      list.hidden = true;
      settings.hidden = false;
      settings.appendChild(passwordSettings());
    }
    setupClamps($("view-admin"));
  }

  function renderAll() {
    renderAccount(); renderModeSwitch(); renderChips(); renderWhere(); renderCityFilter(); renderEvents(); renderForm(); renderMine(); renderAdmin();
  }

  // ------------------------------------------------------------------
  // Dane
  // ------------------------------------------------------------------
  // studia z mapy (do ramki przy wydarzeniu i podpowiedzi miejsca); wczytywane raz
  async function loadStudios() {
    const { data, error } = await state.sb.from("studios").select("id,name,city,address,logo_path,verified,created_by").eq("status", "approved").order("name");
    if (error) { console.warn("studios:", error.message); return; }
    state.studios = data || [];
    state.studioById = Object.fromEntries(state.studios.map((s) => [s.id, s]));
    renderEvents();
  }
  async function loadEvents() {
    const { data, error } = await state.sb.from("events").select("*").eq("status", "approved").order("date_start");
    state.eventsLoaded = true;
    state.eventsError = !!error;
    if (error) console.error(error);
    state.events = data || [];
    if (state.filter.with && !state.withInit) { state.withInit = true; personPastDefault(); }
    renderAll();
    openFromLink();
  }
  async function loadMine() {
    if (!state.user) { state.mine = []; return; }
    const { data, error } = await state.sb.from("events").select("*").eq("created_by", state.user.id).order("created_at", { ascending: false });
    if (error) console.error(error);
    state.mine = data || [];
    renderMine();
  }
  async function loadPending() {
    if (!state.isAdmin) { state.pending = []; return; }
    const { data, error } = await state.sb.from("events").select("*").eq("status", "pending").order("date_start");
    if (error) console.error(error);
    state.pending = data || [];
    renderAdmin();
  }
  async function onAuth(session) {
    state.user = session ? session.user : null;
    state.isAdmin = false;
    state.authReady = true;
    if (state.user) {
      const { data } = await state.sb.rpc("is_admin");
      state.isAdmin = data === true;
    }
    await Promise.all([loadMine(), loadPending()]);
    if (state.isAdmin) loadEvents().then(backfillCoords); // świeża lista, potem uzupełnianie pinezek w tle
    const after = store.get("ae-after-login");
    if (state.user && after) { store.del("ae-after-login"); location.hash = "#" + after; setView(after); return; }
    setView(viewFromHash() || state.view);
  }

  // ------------------------------------------------------------------
  // Start
  // ------------------------------------------------------------------
  store.del("ae-geo"); // sprzątanie po starej wersji mapy, która zapamiętywała współrzędne w przeglądarce

  // błąd z linku logowania (np. wygasły link)
  const rawHash = location.hash || "";
  if (/error_description=|error_code=/.test(rawHash)) {
    history.replaceState(null, "", location.pathname + "#" + (store.get("ae-after-login") || "add"));
    setTimeout(() => notice("bad", t().linkExpired), 0);
  }

  const configured = CFG.supabaseUrl && CFG.supabaseAnonKey && !/WKLEJ/.test(CFG.supabaseAnonKey) && window.supabase;
  if (configured) {
    state.sb = window.supabase.createClient(CFG.supabaseUrl, CFG.supabaseAnonKey, {
      auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true },
    });
  }
  state.mode = ["map", "month"].includes(store.get("ae-mode")) ? store.get("ae-mode") : "list";
  state.view = viewFromHash() || "events";
  applyText();
  setView(state.view);

  if (state.sb) {
    loadEvents();
    loadStudios();
    let first = true;
    state.sb.auth.onAuthStateChange((event, session) => {
      // po kliknięciu linku z maila usuwamy tokeny z paska adresu
      if (/access_token=/.test(location.hash)) history.replaceState(null, "", location.pathname + "#" + (store.get("ae-after-login") || state.view));
      if (event === "INITIAL_SESSION" || event === "SIGNED_IN" || event === "SIGNED_OUT" || first) {
        first = false;
        // poza callbackiem, żeby nie blokować klienta Supabase
        setTimeout(() => onAuth(session), 0);
      }
    });
  }
})();
