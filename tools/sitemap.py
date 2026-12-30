# Aerial · mapa strony dla wyszukiwarek (sitemap.xml)
#
# Pobiera z bazy zatwierdzone studia i producentów (publicznym kluczem, jak strona)
# i zapisuje sitemap.xml w głównym folderze. Uruchamia go automatycznie GitHub
# (.github/workflows/pages.yml), ręcznie:
#   python3 tools/sitemap.py
# Ogłoszeń nie dodajemy (większość znika po wybranym czasie).
import datetime
from common import ROOT, SITE, get, studio_slug, maker_slug, cities, slugify, studio_indexed, city_indexed, person_indexed


def day(iso): return (iso or "")[:10]


studios = get("studios", "id,name,city,address,lat,updated_at,verified,description")
makers = get("makers", "id,name,city,updated_at")
# data „ostatniej zmiany” list = najnowszy wpis (zamiast dzisiejszej daty, żeby plik nie zmieniał się codziennie bez powodu)
last_s = max((day(s["updated_at"]) for s in studios), default="2026-11-05")
last_m = max((day(m["updated_at"]) for m in makers), default="2026-11-05")
last = max(last_s, last_m)
urls = [(f"{SITE}/", last, "1.0"), (f"{SITE}/calendar/", last, "0.9"), (f"{SITE}/studios/", last_s, "0.9"),
        (f"{SITE}/board/", last, "0.7"), (f"{SITE}/makers/", last_m, "0.8"), (f"{SITE}/library/", "2026-12-25", "0.8"), (f"{SITE}/polityka-prywatnosci.html", "2026-11-09", "0.2")]
# strony miast (jak na mapie: tylko studia z pinezką)
for slug, name, rows in cities([s for s in studios if s.get("lat") is not None]):
    if not city_indexed(rows):
        continue
    urls.append((f"{SITE}/studios/{slug}", max(day(s["updated_at"]) for s in rows), "0.7"))
for s in studios:
    if not studio_indexed(s):
        continue
    urls.append((f"{SITE}/studios/{studio_slug(studios, s)}", day(s["updated_at"]), "0.6"))
for m in makers:
    urls.append((f"{SITE}/makers/{maker_slug(makers, m)}", day(m["updated_at"]), "0.6"))
# nadchodzące wydarzenia (link jak w kalendarzu: /calendar/?e=<tytuł>-<id8>)
today = datetime.date.today().isoformat()
for ev in get("events", "id,title,date_end,date_start,updated_at", order="date_start"):
    if (ev.get("date_end") or ev.get("date_start") or "") >= today:
        param = "-".join(x for x in [slugify(ev["title"] or "")[:50].rstrip("-"), ev["id"][:8]] if x)
        urls.append((f"{SITE}/calendar/?e={param}", day(ev["updated_at"]), "0.6"))
# prowadzący (link jak w kalendarzu: /calendar/?with=<slug>); data = najnowsza zmiana ich wydarzeń
people, count = {}, {}
for ev in get("events", "instructors,updated_at", order="date_start"):
    for key in {slugify(name or "") for name in ev.get("instructors") or []}:
        if key:
            count[key] = count.get(key, 0) + 1
            people[key] = max(people.get(key, ""), day(ev["updated_at"]))
for key, mod in sorted(people.items()):
    if not person_indexed(count[key]):
        continue
    urls.append((f"{SITE}/calendar/?with={key}", mod, "0.5"))

xml = ['<?xml version="1.0" encoding="UTF-8"?>', '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">']
for loc, mod, pri in urls:
    xml.append(f"  <url><loc>{loc}</loc><lastmod>{mod}</lastmod><priority>{pri}</priority></url>")
xml.append("</urlset>")
out = "\n".join(xml) + "\n"
path = ROOT / "sitemap.xml"
if not path.exists() or path.read_text() != out:
    path.write_text(out)
print(f"sitemap.xml: {len(urls)} adresów")
