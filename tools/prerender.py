# Aerial · osobne strony studiów i producentów (podgląd linku w Facebooku, Messengerze, Google)
#
# Dla każdego zatwierdzonego studia i producenta zapisuje:
#   p/studios/<slug>.html, p/makers/<slug>.html  kopia index.html z nazwą, miastem, opisem,
#                                                 adresem kanonicznym i danymi dla Google w nagłówku
#   p/og/studios/<slug>.jpg, p/og/makers/<slug>.jpg  obrazek podglądu 1200×630 (logo albo pierwsza litera)
#   p/events/<…>.html, p/people/<slug>.html       wydarzenia i prowadzący (podawane pod /calendar/?e= i ?with=)
#   p/hub/<…>.html                                strona główna, Studia, Kalendarz, Ogłoszenia, Producenci, Biblioteka
#                                                 z tytułem i treścią w samym HTML
# Najkrótsze strony dostają noindex (reguły w common.py).
# .htaccess podaje te pliki pod zwykłymi adresami (/studios/<slug>), a strona działa dalej
# tak samo, bo to ten sam index.html. Pliki usuniętych wpisów są kasowane.
#
# Uruchamia go automatycznie GitHub (.github/workflows/pages.yml) co kilka godzin
# i po każdej zmianie strony. Ręcznie:  python3 tools/prerender.py   (potrzebny Pillow)
import html, io, json, re, urllib.request
from PIL import Image, ImageDraw, ImageFont, ImageOps
from common import ROOT, SITE, URL, get, studio_slug, maker_slug, cities, slugify, studio_indexed, city_indexed, person_indexed

OUT = ROOT / "p"
FONTS = ROOT / "tools" / "fonts"
VIOLET, LILAC, LIME, WHITE = (75, 51, 115), (202, 194, 223), (209, 223, 168), (255, 255, 255)
DISC = {"hoop": "koło", "silks": "szarfy", "rope": "lina", "hammock": "hamak", "aerial_yoga": "aerial joga",
        "trapeze": "trapez", "straps": "pasy", "pole": "pole", "hair": "wiszenie na włosach", "other": "inne przyrządy"}
PROD = {"hoops": "koła", "silks": "szarfy i tkaniny", "frames": "ramy i stojaki", "rigging": "sprzęt do zawieszenia",
        "costumes": "stroje", "mats": "materace", "accessories": "akcesoria", "other": "inne"}
written = set()
# obrazki robimy od nowa tylko, gdy zmieniła się ich treść (nazwa, podpis, logo); dzięki temu
# uruchomienie na innym komputerze (inna wersja Pillow) nie podmienia wszystkich plików
MANIFEST = OUT / "og" / "manifest.json"
try:
    old_manifest = json.loads(MANIFEST.read_text())
except Exception:
    old_manifest = {}
new_manifest = {}


def font(name, size, weight):
    f = ImageFont.truetype(str(FONTS / name), size)
    try:
        f.set_variation_by_axes([weight] if name.startswith("Unbounded") else [14, weight])
    except Exception:
        pass
    return f


def write(path, data):
    """Zapis tylko przy zmianie, żeby GitHub nie robił pustych commitów."""
    path.parent.mkdir(parents=True, exist_ok=True)
    written.add(path)
    if not path.exists() or path.read_bytes() != data:
        path.write_bytes(data)
        return True
    return False


def wrap(draw, text, f, width, lines):
    words, out, cur = text.split(), [], ""
    for w in words:
        test = (cur + " " + w).strip()
        if draw.textlength(test, font=f) <= width:
            cur = test
        else:
            if cur:
                out.append(cur)
            cur = w
    if cur:
        out.append(cur)
    if len(out) > lines:
        out = out[:lines]
        while draw.textlength(out[-1] + "…", font=f) > width and " " in out[-1]:
            out[-1] = out[-1].rsplit(" ", 1)[0]
        out[-1] += "…"
    return out


def logo_image(path):
    if not path:
        return None
    try:
        raw = urllib.request.urlopen(f"{URL}/storage/v1/object/public/logos/{path}", timeout=20).read()
        return Image.open(io.BytesIO(raw)).convert("RGBA")
    except Exception as e:
        print("  logo nie wczytane:", path, e)
        return None


def card(name, line2, logo):
    """Obrazek 1200×630: fioletowe tło, koło z logo (albo pierwszą literą), nazwa, miasto i dyscypliny."""
    im = Image.new("RGB", (1200, 630), VIOLET)
    d = ImageDraw.Draw(im)
    cx, cy, r = 250, 300, 170
    if logo:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=WHITE)
        inner = ImageOps.contain(logo, (int(r * 1.45), int(r * 1.45)), Image.LANCZOS)
        mask = Image.new("L", (1200, 630), 0)
        ImageDraw.Draw(mask).ellipse((cx - r + 4, cy - r + 4, cx + r - 4, cy + r - 4), fill=255)
        layer = Image.new("RGBA", (1200, 630), (0, 0, 0, 0))
        layer.paste(inner, (cx - inner.width // 2, cy - inner.height // 2), inner)
        im.paste(layer.convert("RGB"), (0, 0), Image.composite(layer.split()[3], Image.new("L", (1200, 630), 0), mask))
    else:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=LILAC)
        letter = (re.search(r"\w", name) or re.search(r".", "•")).group(0).upper()
        f = font("Unbounded.ttf", 170, 500)
        d.text((cx, cy + 8), letter, font=f, fill=VIOLET, anchor="mm")
    x, w = 480, 660
    size = 64
    while True:
        f = font("Unbounded.ttf", size, 500)
        lines = wrap(d, name, f, w, 3)
        if len(lines) <= 2 or size <= 44:
            break
        size -= 6
    y = 300 - (len(lines) * (size + 14)) // 2 - 30
    for ln in lines:
        d.text((x, y), ln, font=f, fill=WHITE)
        y += size + 14
    f2 = font("DMSans.ttf", 34, 500)
    for ln in wrap(d, line2, f2, w, 2):
        d.text((x, y + 14), ln, font=f2, fill=LILAC)
        y += 46
    d.text((x, 540), "Aerial w Polsce · aerial.cyrkarium.com", font=font("DMSans.ttf", 28, 500), fill=LIME)
    buf = io.BytesIO()
    im.save(buf, "JPEG", quality=86, optimize=True)
    return buf.getvalue()


def og_image(kind, slug, name, line2, logo_path):
    key = f"{kind}/{slug}"
    sig = json.dumps([name, line2, logo_path or "", 2], ensure_ascii=False)
    path = OUT / "og" / kind / f"{slug}.jpg"
    new_manifest[key] = sig
    written.add(path)
    if path.exists() and old_manifest.get(key) == sig:
        return 0
    return write(path, card(name, line2, logo_image(logo_path)))


def short(text, n=155):
    t = re.sub(r"\s+", " ", text or "").strip()
    return t if len(t) <= n else t[: n - 1].rsplit(" ", 1)[0] + "…"


TEMPLATE = (ROOT / "index.html").read_text()


def esc(t):
    return html.escape(str(t or ""), quote=True)


def static_block(parts):
    """Treść strony w samym HTML (nazwa, adres, opis, linki). Wyszukiwarki i podglądy widzą ją
    bez uruchamiania skryptów, więc strony nie wyglądają jak duplikaty. Aplikacja usuwa ją po starcie."""
    body = "\n".join(x for x in parts if x)
    return (f'<article id="seo-static" style="max-width:720px;margin:24px auto;padding:0 16px;font-family:sans-serif;line-height:1.5">\n'
            f'{body}\n</article>\n')


def a(href, text):
    return f'<a href="{esc(href)}">{esc(text)}</a>' if href else ""


def para(*bits):
    t = " · ".join(esc(b) for b in bits if b)
    return f"<p>{t}</p>" if t else ""


def text_block(t):
    t = (t or "").strip()
    return "".join(f"<p>{esc(x)}</p>" for x in re.split(r"\n\s*\n|\n", t) if x.strip())


def page(title, desc, url, image, alt, ld, template=None, body="", index=True, before="<body>"):
    e = lambda s: html.escape(s, quote=True)
    h = template or TEMPLATE
    subs = [
        (r"<title>.*?</title>", f"<title>{e(title)}</title>"),
        (r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{e(desc)}">'),
        (r'<meta property="og:title" content="[^"]*">', f'<meta property="og:title" content="{e(title)}">'),
        (r'<meta property="og:description" content="[^"]*">', f'<meta property="og:description" content="{e(desc)}">'),
        (r'<meta property="og:image" content="[^"]*">', f'<meta property="og:image" content="{e(image)}">'),
        (r'<meta property="og:image:alt" content="[^"]*">', f'<meta property="og:image:alt" content="{e(alt)}">'),
    ]
    if template:  # kalendarz ma już adres kanoniczny i og:url w nagłówku
        subs += [(r'<link rel="canonical" href="[^"]*">', f'<link rel="canonical" href="{e(url)}">'),
                 (r'<meta property="og:url" content="[^"]*">', f'<meta property="og:url" content="{e(url)}">')]
    for pat, rep in subs:
        h, n = re.subn(pat, lambda _m: rep, h, count=1)
        if pat.startswith("<meta property=\"og:image:alt") and n == 0:  # kalendarz nie ma og:image:alt
            h = h.replace("</head>", f'  <meta property="og:image:alt" content="{e(alt)}">\n</head>', 1)
            continue
        assert n == 1, pat
    extra = ("" if index else '  <meta name="robots" content="noindex, follow">\n') + ("" if template else f'  <link rel="canonical" id="canonical" href="{e(url)}">\n'
             f'  <meta property="og:url" content="{e(url)}">\n') + (
             f'  <script type="application/ld+json">{json.dumps(ld, ensure_ascii=False).replace("</", "<\\/")}</script>\n'
             "  <!-- wygenerowane przez tools/prerender.py, nie edytuj ręcznie -->\n")
    h = h.replace("</head>", extra + "</head>", 1)
    if body:
        assert h.count(before) == 1, before
        h = h.replace(before, "<body>\n" + body if before == "<body>" else body + before, 1)
    return h.encode()


def links(*urls):
    return [u for u in urls if u and re.match(r"^https?://", u)]


changed = 0
studios = get("studios", "id,name,city,address,lat,lng,disciplines,description,website_url,instagram_url,facebook_url,logo_path,verified")
city_of = {s["id"]: (cslug, cname) for cslug, cname, rows in cities([s for s in studios if s.get("lat") is not None]) for s in rows}
for s in studios:
    slug = studio_slug(studios, s)
    url = f"{SITE}/studios/{slug}"
    disc = [DISC.get(k, k) for k in (s.get("disciplines") or [])]
    line2 = s["city"] + (" · " + ", ".join(disc[:4]) if disc else "")
    desc = short(s.get("description")) or f"Studio aerial w mieście {s['city']}: {', '.join(disc) or 'zajęcia aerial'}. Na mapie Aerial w Polsce."
    img = f"{SITE}/p/og/studios/{slug}.jpg"
    ld = {"@context": "https://schema.org", "@type": "SportsActivityLocation", "name": s["name"], "url": url,
          "description": desc, "image": img,
          "address": {"@type": "PostalAddress", "addressLocality": s["city"], "addressCountry": "PL",
                      **({"streetAddress": s["address"]} if s.get("address") else {})}}
    if s.get("lat") is not None:
        ld["geo"] = {"@type": "GeoCoordinates", "latitude": s["lat"], "longitude": s["lng"]}
    same = links(s.get("website_url"), s.get("instagram_url"), s.get("facebook_url"))
    if same:
        ld["sameAs"] = same
    changed += og_image("studios", slug, s["name"], line2, s.get("logo_path"))
    cslug, cname = city_of.get(s["id"], (None, s["city"]))
    body = static_block([
        f"<h1>{esc(s['name'])}</h1>",
        para(s["city"], s.get("address")),
        text_block(s.get("description")),
        f"<p>Zajęcia: {esc(', '.join(disc))}</p>" if disc else "",
        "<p>" + " · ".join(x for x in [a(s.get("website_url"), "Strona studia"), a(s.get("instagram_url"), "Instagram"),
                                       a(s.get("facebook_url"), "Facebook")] if x) + "</p>" if same else "",
        "<p>" + " · ".join(x for x in [a(f"/studios/{cslug}" if cslug else None, f"Studia aerial: {cname}"),
                                       a("/studios/", "Mapa studiów aerial w Polsce")] if x) + "</p>",
    ])
    changed += write(OUT / "studios" / f"{slug}.html",
                     page(f"{s['name']} · {s['city']} · Aerial w Polsce", desc, url, img, f"{s['name']}, {line2}", ld, body=body, index=studio_indexed(s)))

# strony miast: /studios/krakow
def plural_pl(n, one, few, many):
    if n == 1:
        return one
    return few if 2 <= n % 10 <= 4 and not 12 <= n % 100 <= 14 else many


studio_slugs = {studio_slug(studios, s) for s in studios}
for cslug, cname, rows in cities([s for s in studios if s.get("lat") is not None]):
    if cslug in studio_slugs or cslug in ("add", "edit"):
        print("  pominięte miasto (adres zajęty):", cslug)
        continue
    n = len(rows)
    url = f"{SITE}/studios/{cslug}"
    disc = []
    for s in rows:
        for k in s.get("disciplines") or []:
            if DISC.get(k, k) not in disc:
                disc.append(DISC.get(k, k))
    names = ", ".join(s["name"] for s in rows[:2]) + (" i inne" if n > 2 else "")
    count = f"{n} {plural_pl(n, 'studio', 'studia', 'studiów')} aerial"
    desc = short(f"{count} w mieście {cname}: {', '.join(disc[:5])}. {names}. Mapa studiów, open training, wynajem sali i wydarzenia.", 200)
    img = f"{SITE}/p/og/cities/{cslug}.jpg"
    ld = {"@context": "https://schema.org", "@type": "ItemList", "name": f"Studia aerial: {cname}", "url": url,
          "numberOfItems": n,
          "itemListElement": [{"@type": "ListItem", "position": i + 1, "name": s["name"],
                               "url": f"{SITE}/studios/{studio_slug(studios, s)}"} for i, s in enumerate(rows)]}
    changed += og_image("cities", cslug, cname, count + (" · " + ", ".join(disc[:4]) if disc else ""), None)
    body = static_block([
        f"<h1>Studia aerial: {esc(cname)}</h1>",
        f"<p>{esc(count)}" + (f": {esc(', '.join(disc))}" if disc else "") + ".</p>",
        "<ul>" + "".join(f"<li>{a('/studios/' + studio_slug(studios, s), s['name'])}" + (f" · {esc(s['address'])}" if s.get("address") else "") + "</li>"
                         for s in rows) + "</ul>",
        f"<p>{a('/studios/', 'Mapa studiów aerial w Polsce')} · {a('/calendar/', 'Kalendarz wydarzeń aerial')}</p>",
    ])
    changed += write(OUT / "studios" / f"{cslug}.html",
                     page(f"Studia aerial: {cname} ({n}) · Aerial w Polsce", desc, url, img, f"{cname}: {count}", ld, body=body, index=city_indexed(rows)))

# wydarzenia z kalendarza: /calendar/?e=<tytuł>-<id8> (.htaccess podaje p/events/<to samo>.html)
import datetime
CAL_TEMPLATE = (ROOT / "calendar" / "index.html").read_text()
TYPES = {"competition": "zawody", "workshop": "warsztaty", "course": "kurs / szkolenie", "festival": "festiwal", "camp": "obóz / intensyw",
         "meetup": "zjazd / jam", "show": "pokaz", "photoshoot": "sesja zdjęciowa"}
MONTHS = ["sty", "lut", "mar", "kwi", "maj", "cze", "lip", "sie", "wrz", "paź", "lis", "gru"]


def when(a, b):
    da, db = datetime.date.fromisoformat(a), datetime.date.fromisoformat(b or a)
    if da == db:
        return f"{da.day} {MONTHS[da.month - 1]} {da.year}"
    if (da.year, da.month) == (db.year, db.month):
        return f"{da.day}–{db.day} {MONTHS[da.month - 1]} {da.year}"
    return f"{da.day} {MONTHS[da.month - 1]} – {db.day} {MONTHS[db.month - 1]} {db.year}"


studio_by_id = {s["id"]: s for s in studios}
since = (datetime.date.today() - datetime.timedelta(days=7)).isoformat()
events = [ev for ev in get("events", "id,title,type,date_start,date_end,city,venue,organizer,description,price_pln,currency,country,is_free,reg_url,reg_deadline,created_at,studio_id,instructors,cancelled_at,cancel_note", order="date_start")
          if (ev.get("date_end") or ev.get("date_start") or "") >= since]
for ev in events:
    param = "-".join(x for x in [slugify(ev["title"] or "")[:50].rstrip("-"), ev["id"][:8]] if x)
    url = f"{SITE}/calendar/?e={param}"
    cancelled = bool(ev.get("cancelled_at"))
    line2 = " · ".join(x for x in [when(ev["date_start"], ev.get("date_end")), ev.get("city"), TYPES.get(ev.get("type"), "")] if x)
    if cancelled:  # odwołane: zostaje strona z jasną informacją, Google dostaje EventCancelled
        line2 = "ODWOŁANE · " + line2
    note = (ev.get("cancel_note") or "") if cancelled else ""
    desc = short(" ".join(x for x in [f"{line2}.", note, ev.get("description") or ""] if x), 200)
    img = f"{SITE}/p/og/events/{param}.jpg"
    ld = {"@context": "https://schema.org", "@type": "Event", "name": ev["title"], "url": url, "image": img,
          "startDate": ev["date_start"], "endDate": ev.get("date_end") or ev["date_start"],
          "eventAttendanceMode": "https://schema.org/OfflineEventAttendanceMode", "eventStatus": "https://schema.org/EventCancelled" if cancelled else "https://schema.org/EventScheduled",
          "description": short(ev.get("description") or line2, 300),
          "location": {"@type": "Place", "name": ev.get("venue") or ev.get("city"),
                       "address": {"@type": "PostalAddress", "addressLocality": ev.get("city"), "addressCountry": ev.get("country") or "PL"}}}
    people = [x for x in (ev.get("instructors") or []) if x]
    if people:
        ld["performer"] = [{"@type": "Person", "name": x} for x in people]
    host = studio_by_id.get(ev.get("studio_id"))
    if ev.get("organizer") or host:
        ld["organizer"] = {"@type": "Organization", "name": ev.get("organizer") or host["name"]}
        if host:  # wydarzenie przypięte do studia: link do jego profilu
            ld["organizer"]["url"] = f"{SITE}/studios/{studio_slug(studios, host)}"
    # oferta tylko ze znaną ceną (Google ostrzega o braku ceny); dostępność tylko, gdy zapisy trwają
    price = 0 if ev.get("is_free") else ev.get("price_pln")
    if ev.get("reg_url") and price is not None and not cancelled:
        ld["offers"] = {"@type": "Offer", "url": ev["reg_url"], "price": price, "priceCurrency": ev.get("currency") or "PLN"}
        if ev.get("created_at"):
            ld["offers"]["validFrom"] = ev["created_at"][:10]
        if (ev.get("reg_deadline") or ev["date_start"]) >= datetime.date.today().isoformat():
            ld["offers"]["availability"] = "https://schema.org/InStock"
    changed += og_image("events", param, ev["title"], line2, None)
    body = static_block([
        f"<h1>{esc(ev['title'])}</h1>",
        para(line2),
        f"<p><strong>To wydarzenie zostało odwołane.</strong> {esc(ev.get('cancel_note') or '')}</p>" if cancelled else "",
        f"<p>Prowadzi: {esc(', '.join(people))}</p>" if people else "",
        para(ev.get("venue"), ev.get("organizer") and f"Organizator: {ev['organizer']}"),
        text_block(ev.get("description")),
        f"<p>{a(ev.get('reg_url'), 'Zapisy i szczegóły')}</p>" if ev.get("reg_url") and not cancelled else "",
        f"<p>{a('/calendar/', 'Kalendarz wydarzeń aerial')} · {a('/studios/', 'Mapa studiów aerial')}</p>",
    ])
    changed += write(OUT / "events" / f"{param}.html",
                     page(f"{ev['title']} · {line2} · Aerial w Polsce", desc, url, img, f"{ev['title']}, {line2}", ld, CAL_TEMPLATE, body))

# prowadzący: /calendar/?with=<slug> → lista wszystkich wydarzeń tej osoby (tylko imię i nazwisko z wydarzeń,
# bez zdjęć i kontaktów; profil z opisem i zdjęciem instruktor może kiedyś uzupełnić sam)
today = datetime.date.today().isoformat()
people = {}
for ev in get("events", "id,title,type,date_start,date_end,city,instructors,cancelled_at", order="date_start"):
    for name in dict.fromkeys(x.strip() for x in (ev.get("instructors") or []) if x and x.strip()):
        key = slugify(name)
        if key:
            people.setdefault(key, {"name": name, "events": []})["events"].append(ev)
for key, person in people.items():
    name, evs = person["name"], person["events"]
    up = [e for e in evs if (e.get("date_end") or e["date_start"]) >= today]
    past = [e for e in evs if (e.get("date_end") or e["date_start"]) < today][::-1]
    n = len(evs)
    url = f"{SITE}/calendar/?with={key}"
    line2 = f"{n} {plural_pl(n, 'wydarzenie', 'wydarzenia', 'wydarzeń')} aerial w kalendarzu"
    cities_ = list(dict.fromkeys(e["city"] for e in evs if e.get("city")))
    desc = short(f"{name}: warsztaty i wydarzenia aerial" + (f" ({', '.join(cities_[:4])})" if cities_ else "")
                 + (f". Najbliższe: {up[0]['title']}, {when(up[0]['date_start'], up[0].get('date_end'))}." if up else "."), 200)
    img = f"{SITE}/p/og/people/{key}.jpg"
    ld = {"@context": "https://schema.org", "@type": "Person", "name": name, "url": url}

    def item(e):
        param = "-".join(x for x in [slugify(e["title"] or "")[:50].rstrip("-"), e["id"][:8]] if x)
        bits = [when(e["date_start"], e.get("date_end")), e.get("city"), "odwołane" if e.get("cancelled_at") else ""]
        return f'<li>{a(f"/calendar/?e={param}", e["title"])} · {esc(" · ".join(b for b in bits if b))}</li>'
    changed += og_image("people", key, name, line2, None)
    body = static_block([
        f"<h1>{esc(name)}</h1>",
        f"<p>Warsztaty i wydarzenia aerial, które prowadzi {esc(name)}.</p>",
        ("<h2>Nadchodzące</h2><ul>" + "".join(item(e) for e in up) + "</ul>") if up else "",
        ("<h2>Minione</h2><ul>" + "".join(item(e) for e in past) + "</ul>") if past else "",
        f"<p>{a('/calendar/', 'Kalendarz wydarzeń aerial')} · {a('/studios/', 'Mapa studiów aerial')}</p>",
    ])
    changed += write(OUT / "people" / f"{key}.html",
                     page(f"{name} · warsztaty aerial · Aerial w Polsce", desc, url, img, f"{name}, {line2}", ld, CAL_TEMPLATE, body, index=person_indexed(n)))

makers = get("makers", "id,name,city,products,description,website_url,shop_url,instagram_url,facebook_url,logo_path")
for m in makers:
    slug = maker_slug(makers, m)
    url = f"{SITE}/makers/{slug}"
    prod = [PROD.get(k, k) for k in (m.get("products") or [])]
    line2 = m["city"] + (" · " + ", ".join(prod[:4]) if prod else "")
    desc = short(m.get("description")) or f"Producent sprzętu aerial, {m['city']}: {', '.join(prod)}. Na liście Aerial w Polsce."
    img = f"{SITE}/p/og/makers/{slug}.jpg"
    ld = {"@context": "https://schema.org", "@type": "Organization", "name": m["name"], "url": url,
          "description": desc, "image": img,
          "address": {"@type": "PostalAddress", "addressLocality": m["city"], "addressCountry": "PL"}}
    same = links(m.get("website_url"), m.get("shop_url"), m.get("instagram_url"), m.get("facebook_url"))
    if same:
        ld["sameAs"] = same
    changed += og_image("makers", slug, m["name"], line2, m.get("logo_path"))
    body = static_block([
        f"<h1>{esc(m['name'])}</h1>",
        para(m["city"], ", ".join(prod)),
        text_block(m.get("description")),
        "<p>" + " · ".join(x for x in [a(m.get("website_url"), "Strona"), a(m.get("shop_url"), "Sklep"),
                                       a(m.get("instagram_url"), "Instagram"), a(m.get("facebook_url"), "Facebook")] if x) + "</p>" if same else "",
        f"<p>{a('/makers/', 'Producenci sprzętu aerial w Polsce')}</p>",
    ])
    changed += write(OUT / "makers" / f"{slug}.html",
                     page(f"{m['name']} · {m['city']} · Aerial w Polsce", desc, url, img, f"{m['name']}, {line2}", ld, body=body))

# strony główne działów: ten sam index.html, ale z własnym tytułem, opisem i treścią w samym HTML.
# Tytuły są też w i18n.js (pageTitles), bo aplikacja ustawia je ponownie po starcie.
OG = f"{SITE}/assets/og-image.jpg"
HOME_MARK, CAL_MARK = "  <!-- STRONA GŁÓWNA -->", '  <section class="intro cal-intro"'


def event_li(e):
    param = "-".join(x for x in [slugify(e["title"] or "")[:50].rstrip("-"), e["id"][:8]] if x)
    return f'<li>{a(f"/calendar/?e={param}", e["title"])} · {esc(" · ".join(x for x in [when(e["date_start"], e.get("date_end")), e.get("city")] if x))}</li>'


def hub(name, path, title, desc, parts, template=None, ld=None):
    body = '  <div id="seo-static" class="view">\n' + "\n".join(x for x in parts if x) + "\n  </div>\n\n"
    ld = ld or {"@context": "https://schema.org", "@type": "CollectionPage", "name": title, "url": SITE + path, "description": desc}
    return write(OUT / "hub" / f"{name}.html", page(title, desc, SITE + path, OG, title, ld, template, body,
                                                   before=CAL_MARK if template else HOME_MARK))


all_cities = cities(studios)
map_cities = {c for c, _, _ in cities([s for s in studios if s.get("lat") is not None])}
coming = [e for e in events if (e.get("date_end") or e["date_start"]) >= today and not e.get("cancelled_at")]
n_s, n_c = len(studios), len(all_cities)
in_cities = f"{n_s} {plural_pl(n_s, 'studio', 'studia', 'studiów')} w {n_c} {'mieście' if n_c == 1 else 'miastach'}"
by_city = "".join(
    f"<h2>{a('/studios/' + c, name) if c in map_cities and city_indexed(rows) else esc(name)}</h2><ul>"
    + "".join(f"<li>{a('/studios/' + studio_slug(studios, s), s['name'])}"
              + (f" · {esc(', '.join(DISC.get(k, k) for k in s['disciplines']))}" if s.get("disciplines") else "") + "</li>" for s in rows)
    + "</ul>" for c, name, rows in sorted(all_cities, key=lambda x: slugify(x[1])))
changed += hub("home", "/", "Aerial w Polsce: studia, warsztaty i zawody · Fundacja Cyrkarium",
    f"{in_cities}, kalendarz warsztatów i zawodów, ogłoszenia, producenci sprzętu i biblioteka. Wszystko o akrobatyce powietrznej w Polsce.", [
    "<h1>Wszystko o aerialu w Polsce</h1>",
    "<p>Gdzie trenować, na jakie wydarzenia jechać, u kogo kupić sprzęt i z kim stworzyć duet. Zbieramy to w jednym miejscu razem ze społecznością. Prowadzi Fundacja Cyrkarium.</p>",
    f"<h2>{a('/studios/', 'Studia aerial')}</h2><p>{in_cities}: koło, szarfy, lina, hamak, trapez i aerial joga.</p>",
    "<ul>" + "".join(f"<li>{a('/studios/' + c, 'Studia aerial: ' + name)} ({len(rows)})</li>" for c, name, rows in all_cities if c in map_cities and city_indexed(rows)) + "</ul>",
    f"<h2>{a('/calendar/', 'Najbliższe wydarzenia')}</h2><ul>" + "".join(event_li(e) for e in coming[:12]) + "</ul>" if coming else "",
    f"<h2>{a('/board/', 'Ogłoszenia')}</h2><p>Partnerzy do duetu, sprzęt i stroje, sale i zastępstwa.</p>",
    f"<h2>{a('/makers/', 'Producenci')}</h2><p>Polskie marki, które szyją szarfy, robią koła, ramy i stroje.</p>",
    f"<h2>{a('/library/', 'Biblioteka')}</h2><p>Darmowe przewodniki i książki o aerialu, także po polsku.</p>",
    ], ld={"@context": "https://schema.org", "@type": "WebSite", "name": "Aerial w Polsce", "url": SITE + "/", "inLanguage": "pl",
           "publisher": {"@type": "Organization", "name": "Fundacja Cyrkarium", "url": "https://cyrkarium.com/"}})
changed += hub("studios", "/studios/", "Studia aerial w Polsce: mapa i lista miast · Aerial w Polsce",
    f"Gdzie trenować akrobatykę powietrzną: {in_cities}. Koło, szarfy, lina, hamak, trapez, pasy i aerial joga.", [
    "<h1>Gdzie trenować aerial w Polsce</h1>", f"<p>{in_cities}.</p>", by_city])
changed += hub("calendar", "/calendar/", "Kalendarz aerial: warsztaty, zawody i obozy · Aerial w Polsce",
    f"Warsztaty, zawody, festiwale i obozy akrobatyki powietrznej. Nadchodzące wydarzenia w kalendarzu: {len(coming)}.", [
    "<h1>Kalendarz wydarzeń aerial</h1>", "<p>Zawody, warsztaty, festiwale i obozy akrobatyki powietrznej w jednym miejscu.</p>",
    "<ul>" + "".join(event_li(e) for e in coming) + "</ul>" if coming else ""], CAL_TEMPLATE)
changed += hub("board", "/board/", "Ogłoszenia aerial: sprzęt, partnerzy, sale · Aerial w Polsce",
    "Tablica ogłoszeń dla osób trenujących aerial: partnerzy do duetu, sprzęt i stroje, sale i zastępstwa. Kontakt przez formularz.", [
    "<h1>Ogłoszenia aerial</h1>",
    "<p>Partnerzy do duetu, sprzęt i stroje, sale i zastępstwa. Sprzedaj, kup, oddaj albo poszukaj. Chętni napiszą do Ciebie przez formularz.</p>",
    "<ul><li>Bez publicznych e-maili i telefonów</li><li>Kontakt tylko przez formularz</li><li>Ogłoszenie na stałe albo na wybrany czas</li></ul>"])
changed += hub("makers", "/makers/", "Polscy producenci sprzętu aerial · Aerial w Polsce",
    "Polskie marki, które szyją szarfy, robią koła, ramy i stroje do akrobatyki powietrznej.", [
    "<h1>Polscy producenci aerial</h1>",
    "<ul>" + "".join(f"<li>{a('/makers/' + maker_slug(makers, m), m['name'])} · {esc(m['city'])}" + (f"<p>{esc(m['description'])}</p>" if m.get("description") else "") + "</li>" for m in makers) + "</ul>"])
lib = re.findall(r'title: "((?:[^"\\]|\\.)*)", by: "((?:[^"\\]|\\.)*)",\s*url: "([^"]+)",\s*text: \{\s*pl: "((?:[^"\\]|\\.)*)"', (ROOT / "library.js").read_text())
assert len(lib) == len(re.findall(r"^    title:", (ROOT / "library.js").read_text(), re.M)), "biblioteka: nie wszystkie pozycje odczytane"
unq = lambda t: json.loads(f'"{t}"')
changed += hub("library", "/library/", "Biblioteka aerial: przewodniki i książki · Aerial w Polsce",
    "Przewodniki, podręczniki i książki o akrobatyce powietrznej. Darmowe publikacje i linki do autorów oraz wydawców.", [
    "<h1>Biblioteka aerial</h1>",
    "<p>Przewodniki, podręczniki i książki o akrobatyce powietrznej. Linki prowadzą do autorów, wydawców albo sklepów.</p>",
    "".join(f"<h2>{a(u, unq(t))}</h2><p>{esc(unq(b))}</p><p>{esc(unq(x))}</p>" for t, b, u, x in lib)])

changed += write(MANIFEST, (json.dumps(new_manifest, ensure_ascii=False, indent=0, sort_keys=True) + "\n").encode())

# pliki po usuniętych albo przemianowanych wpisach
removed = 0
for f in OUT.rglob("*"):
    if f.is_file() and f not in written and f.relative_to(OUT).parts[0] not in ("ics", "stats"):  # p/ics: tools/ics.py, p/stats: tools/visits.py
        f.unlink()
        removed += 1
print(f"strony profili: {len(studios)} studiów, {len(makers)} producentów, {len(events)} wydarzeń, {len(people)} prowadzących; zmienione pliki: {changed}, usunięte: {removed}")
