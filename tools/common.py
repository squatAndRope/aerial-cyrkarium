# Aerial · wspólne funkcje dla skryptów w tools/ (mapa strony, strony profili)
import json, re, unicodedata, urllib.request, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
SITE = "https://aerial.cyrkarium.com"
_cfg = (ROOT / "config.js").read_text()
URL = re.search(r'supabaseUrl:\s*"([^"]+)"', _cfg).group(1)
KEY = re.search(r'supabaseAnonKey:\s*"([^"]+)"', _cfg).group(1)


def get(table, cols, order="name"):
    """Zatwierdzone wpisy z bazy, publicznym kluczem (tak jak widzi je strona)."""
    req = urllib.request.Request(f"{URL}/rest/v1/{table}?select={cols}&status=eq.approved&order={order}",
                                 headers={"apikey": KEY})
    return json.load(urllib.request.urlopen(req))


def slugify(x):
    """Ten sam „slug” co w app.js: małe litery, bez polskich znaków, myślniki."""
    x = unicodedata.normalize("NFD", (x or "").lower().strip()).replace("ł", "l")
    x = "".join(c for c in x if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9]+", "-", x).strip("-")[:70]


def unique(rows, x, extra_of):
    """Ta sama reguła co uniqueSlug w app.js (tu wszystkie wpisy są zatwierdzone):
    nazwa + miasto; przy bliźniakach dochodzi ulica, a gdy ulicy brak albo się powtarza, początek id."""
    base = slugify(x["name"] + " " + x["city"])
    if not base:
        return str(x["id"])
    twins = [y for y in rows if slugify(y["name"] + " " + y["city"]) == base]
    if len(twins) < 2:
        return base
    ex = slugify(extra_of(x) or "")
    clash = not ex or sum(1 for y in twins if slugify(extra_of(y) or "") == ex) > 1
    return f"{base}{'-' + ex if ex else ''}-{x['id'][:8]}" if clash else f"{base}-{ex}"


def cities(studios):
    """Miasta ze studiami: [(slug, nazwa, [studia])], najwięcej studiów najpierw (jak cityList w app.js)."""
    m = {}
    for s in studios:
        k = slugify(s["city"])
        if k:
            m.setdefault(k, [s["city"], []])[1].append(s)
    return sorted(((k, v[0], v[1]) for k, v in m.items()), key=lambda x: (-len(x[2]), x[1]))


def studio_slug(rows, s):
    return unique(rows, s, lambda y: y.get("address"))


def maker_slug(rows, m):
    return unique(rows, m, lambda y: "")


# ---- co pokazujemy w wyszukiwarkach (mapa strony i znacznik noindex korzystają z tych samych reguł) ----
# Bardzo krótkie strony i strony, które tylko powtarzają inną, dostają noindex i nie trafiają do mapy strony.
# Na stronie widać je normalnie. Gdy przybędzie treści, przy następnym odświeżeniu same wracają do Google.
MIN_WORDS = 8


def studio_indexed(s):
    """Profil potwierdzony przez studio albo z opisem na co najmniej MIN_WORDS słów."""
    return bool(s.get("verified")) or len(re.findall(r"\w+", s.get("description") or "")) >= MIN_WORDS


def city_indexed(rows):
    """Strona miasta z jednym studiem powtarza profil tego studia."""
    return len(rows) >= 2


def person_indexed(n_events):
    """Strona osoby z jednym wydarzeniem powtarza stronę tego wydarzenia."""
    return n_events >= 2
