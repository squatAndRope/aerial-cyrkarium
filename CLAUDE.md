# aerial.cyrkarium.com

General rules: `~/.claude/CLAUDE.md`. Push to `main` = live (Hostinger).
**Before adding/editing events or studios, read `docs/content.md`.**

## Deploy
- Calendar lives in `calendar/` (not the aerial-events repo).
- After JS/CSS change: bump `?v=` in `index.html` / `calendar/index.html`.
- Push: `git -c http.postBuffer=157286400 push`.
- GitHub Action `pages.yml` (every 6h + on push) runs `tools/sitemap.py`, `prerender.py` (p/studios, p/events, p/og), `ics.py` (p/ics) and commits itself.
- Live check: `curl -s https://aerial.cyrkarium.com/calendar/ | grep -o 'app.js?v=[0-9]*'` (deploy 20–60 s). Action status: `curl -s "https://api.github.com/repos/squatAndRope/aerial-cyrkarium/actions/runs?per_page=2"`.
- Local preview: `python3 -m http.server 8765`; hub has `?demo=1` (fake admin, no writes); calendar has no demo.
- URLs: `/studios/<slug>`, `/board/…`, `/makers/…`, `/account/`, event `/calendar/?e=<title-slug>-<id8>`, feeds `/calendar/feed/<x>.ics`.

## Supabase (ggggimsfdusczeorobpm, shared with calendar)
- Read/verify (public key): `curl -s -G "https://ggggimsfdusczeorobpm.supabase.co/rest/v1/<table>" --data-urlencode "select=…" --data-urlencode "<col>=eq.<v>" -H "apikey: sb_publishable_4n51q63NUKKytiPWOX-UJg_ijE64Euu"`
- Writes: I write `supabase/sql/NN_name.sql` (next number), Klaudia runs it in SQL Editor, replies "Uruchomione", I verify via REST.
- New tables need explicit GRANT (authenticated; service_role if the mail function reads them).
- Guards `studios_guard`/`events_guard` let SQL Editor through; RPCs bypass via flags `aerial.claim` / `aerial.cancel`.
- Edge Function `aerial-notify` (hub mail) is pasted manually in the dashboard; calendar mail `notify` fires only on status change.

## Other
- Weekly event report: cloud task "Zwiad wydarzeń aerial" (Sat 7:55). Don't edit via API (~190 KB config); give Klaudia text to paste.
