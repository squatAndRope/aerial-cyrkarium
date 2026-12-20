# Aerial · kalendarz do subskrypcji (Google Calendar, iPhone / Mac, Outlook)
#
# Zapisuje pliki iCalendar z zatwierdzonymi wydarzeniami:
#   p/ics/all.ics                  wszystkie
#   p/ics/type-<rodzaj>.ics        np. type-competition.ics (tylko zawody)
#   p/ics/disc-<dyscyplina>.ics    np. disc-hoop.ics (tylko koło)
#   p/ics/city-<miasto>.ics        np. city-warszawa.ics
#   p/ics/feeds.json               lista plików dla przycisku „Subskrybuj” w kalendarzu
# .htaccess podaje je pod /calendar/feed/<plik>.ics (z typem text/calendar).
# Wydarzenia są całodniowe (w bazie są tylko daty). Odwołane zostają jako STATUS:CANCELLED,
# więc znikają z telefonów subskrybentów jako odwołane, a nie bez śladu.
#
# Uruchamia go GitHub (.github/workflows/pages.yml) razem z prerender.py. Ręcznie: python3 tools/ics.py
import datetime, json
from common import ROOT, SITE, get, slugify

OUT = ROOT / "p" / "ics"
FEED = f"{SITE}/calendar/feed"
TYPES = {"competition": "Zawody", "workshop": "Warsztaty", "course": "Kursy i szkolenia", "festival": "Festiwale",
         "camp": "Obozy i intensywy", "meetup": "Zjazdy i jamy", "show": "Pokazy", "photoshoot": "Sesje zdjęciowe"}
DISC = {"hoop": "Koło", "silks": "Szarfy", "rope": "Lina", "hammock": "Hamak", "trapeze": "Trapez", "straps": "Pasy",
        "hair": "Wiszenie na włosach"}  # bez osobnego „Pole”: kalendarz jest o aerialu (pole tylko przy mieszanych wydarzeniach)
KEEP_PAST = 60  # dni wstecz: subskrybenci widzą też niedawne wydarzenia


def esc(x):
    return str(x or "").replace("\\", "\\\\").replace(";", "\\;").replace(",", "\\,").replace("\r", "").replace("\n", "\\n")


def fold(line):
    """Linie najwyżej 75 bajtów (RFC 5545), kontynuacja zaczyna się od spacji."""
    out, cur = [], b""
    for ch in line:
        b = ch.encode()
        if len(cur) + len(b) > (75 if not out else 74):
            out.append(cur.decode()); cur = b""
        cur += b
    out.append(cur.decode())
    return "\r\n ".join(out)


def stamp(iso):
    d = datetime.datetime.fromisoformat((iso or "2026-01-01T00:00:00+00:00").replace("Z", "+00:00"))
    return d.astimezone(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")


def discs(ev):
    d = ev.get("disciplines") or []
    return d if d else ([ev["discipline"]] if ev.get("discipline") else [])


def vevent(ev):
    start = datetime.date.fromisoformat(ev["date_start"])
    end = datetime.date.fromisoformat(ev.get("date_end") or ev["date_start"]) + datetime.timedelta(days=1)  # koniec wyłącznie
    param = "-".join(x for x in [slugify(ev["title"] or "")[:50].rstrip("-"), ev["id"][:8]] if x)
    url = f"{SITE}/calendar/?e={param}"
    cancelled = bool(ev.get("cancelled_at"))
    title = ("ODWOŁANE: " if cancelled else "") + (ev.get("title") or "")
    country = ev.get("country") or "PL"
    place = ", ".join(x for x in [ev.get("venue"), ev.get("city"), country if country != "PL" else None] if x)
    bits = []
    if cancelled:
        bits.append("To wydarzenie zostało odwołane." + (" " + ev["cancel_note"] if ev.get("cancel_note") else ""))
    who = [x for x in (ev.get("instructors") or []) if x]
    if who:
        bits.append("Prowadzi: " + ", ".join(who))
    if ev.get("organizer"):
        bits.append("Organizator: " + ev["organizer"])
    if ev.get("description"):
        d = ev["description"].strip()
        bits.append(d if len(d) <= 600 else d[:600].rsplit(" ", 1)[0] + "…")
    if ev.get("reg_url") and not cancelled:
        bits.append("Zapisy: " + ev["reg_url"])
    bits.append("Szczegóły: " + url)
    lines = ["BEGIN:VEVENT", f"UID:{ev['id']}@aerial.cyrkarium.com", f"DTSTAMP:{stamp(ev.get('updated_at') or ev.get('created_at'))}",
             f"DTSTART;VALUE=DATE:{start:%Y%m%d}", f"DTEND;VALUE=DATE:{end:%Y%m%d}", f"SUMMARY:{esc(title)}",
             "DESCRIPTION:" + esc("\n\n".join(bits)), f"URL:{url}",
             "TRANSP:TRANSPARENT", f"STATUS:{'CANCELLED' if cancelled else 'CONFIRMED'}"]
    if place:
        lines.append(f"LOCATION:{esc(place)}")
    if ev.get("lat") is not None and ev.get("lng") is not None:
        lines.append(f"GEO:{ev['lat']};{ev['lng']}")
    lines.append("END:VEVENT")
    return lines


def calendar(name, events):
    lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Fundacja Cyrkarium//Aerial w Polsce//PL", "CALSCALE:GREGORIAN",
             "METHOD:PUBLISH", f"X-WR-CALNAME:{esc(name)}", "X-WR-TIMEZONE:Europe/Warsaw",
             "X-WR-CALDESC:Wydarzenia aerial w Polsce z aerial.cyrkarium.com",
             "REFRESH-INTERVAL;VALUE=DURATION:PT6H", "X-PUBLISHED-TTL:PT6H"]
    for ev in events:
        lines += vevent(ev)
    lines.append("END:VCALENDAR")
    return ("\r\n".join(fold(x) for x in lines) + "\r\n").encode()


def write(path, data, written):
    path.parent.mkdir(parents=True, exist_ok=True)
    written.add(path)
    if not path.exists() or path.read_bytes() != data:
        path.write_bytes(data)
        return True
    return False


since = (datetime.date.today() - datetime.timedelta(days=KEEP_PAST)).isoformat()
today = datetime.date.today().isoformat()
events = [ev for ev in get("events", "id,title,type,discipline,disciplines,date_start,date_end,city,venue,lat,lng,organizer,"
                                     "description,reg_url,instructors,created_at,updated_at,cancelled_at,cancel_note,country", order="date_start")
          if (ev.get("date_end") or ev["date_start"]) >= since]
upcoming = lambda evs: sum(1 for e in evs if (e.get("date_end") or e["date_start"]) >= today and not e.get("cancelled_at"))

feeds, written, changed = [], set(), 0
def feed(key, group, value, label, evs):
    global changed
    if not upcoming(evs):
        return  # bez nadchodzących wydarzeń nie ma czego subskrybować
    changed += write(OUT / f"{key}.ics", calendar(f"Aerial w Polsce · {label}" if group != "all" else "Aerial w Polsce", evs), written)
    feeds.append({"key": key, "group": group, "value": value, "label": label, "count": upcoming(evs), "url": f"{FEED}/{key}.ics"})

# dotychczasowe kalendarze („Aerial w Polsce”) zostają krajowe; zagraniczne mają jeden osobny plik
abroad = [e for e in events if (e.get("country") or "PL") != "PL"]
events = [e for e in events if (e.get("country") or "PL") == "PL"]
feed("all", "all", "", "Wszystkie wydarzenia", events)
feed("abroad", "all", "abroad", "Za granicą", abroad)
for k, label in TYPES.items():
    feed(f"type-{k}", "type", k, label, [e for e in events if e.get("type") == k])
for k, label in DISC.items():
    feed(f"disc-{k}", "disc", k, label, [e for e in events if k in discs(e)])
names = {}
for e in events:
    if e.get("city"):
        names.setdefault(slugify(e["city"]), e["city"])
for slug, name in sorted(names.items(), key=lambda x: slugify(x[1])):
    feed(f"city-{slug}", "city", name, name, [e for e in events if slugify(e.get("city")) == slug])

changed += write(OUT / "feeds.json", (json.dumps(feeds, ensure_ascii=False, indent=1) + "\n").encode(), written)
removed = 0
for f in OUT.glob("*.ics"):
    if f not in written:
        f.unlink(); removed += 1
print(f"kalendarze do subskrypcji: {len(feeds)} plików, {len(events)} wydarzeń; zmienione: {changed}, usunięte: {removed}")
