"""Licznik odwiedzin z GoatCountera zapisany na naszej stronie: p/stats/visits.json

Strony (aerial.cyrkarium.com i cyrkarium.com) czytają liczbę z tego pliku, a nie prosto z GoatCountera,
bo blokery reklam często blokują goatcounter.com i licznik by się nie pokazał.
Uruchamia go GitHub Action co 6 godzin (.github/workflows/pages.yml).
Jeśli GoatCounter nie odpowie, zostaje poprzedni plik.
"""
import json
import re
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "p" / "stats" / "visits.json"
SITES = {"aerial": "aerial-cyrkarium", "cyrkarium": "cyrkarium"}  # nazwy serwisów w GoatCounterze


def total(site: str) -> int | None:
    url = f"https://{site}.goatcounter.com/counter/TOTAL.json"
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "aerial-cyrkarium-bot"})
        with urllib.request.urlopen(req, timeout=20) as r:
            n = int(re.sub(r"\D", "", str(json.load(r)["count"])))
        return n if n > 0 else None
    except Exception as e:  # noqa: BLE001
        print(f"{site}: brak odpowiedzi ({e})")
        return None


old = json.loads(OUT.read_text()) if OUT.exists() else {}
counts = {key: total(site) or old.get(key) for key, site in SITES.items()}
if all(v is None for v in counts.values()):
    print("GoatCounter nie odpowiada, zostaje stary plik.")
    raise SystemExit(0)
if {k: v for k, v in counts.items()} == {k: old.get(k) for k in SITES}:
    print("Liczby bez zmian.")
    raise SystemExit(0)
OUT.parent.mkdir(parents=True, exist_ok=True)
data = {**counts, "updated": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%MZ")}
OUT.write_text(json.dumps(data, ensure_ascii=False) + "\n")
print("odwiedziny:", data)
