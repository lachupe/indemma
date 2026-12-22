---
id: "FIX.1281"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "ee41ff8aa2d8 2026-12-19"
implementers: ["Key scheme session (14989315-757d-4c8e-b754-f2ecd2226a98)"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "ee41ff8aa2", "verdict": "land", "check": ["hud_smoke"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "ee41ff8aa2d8 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1281 — hud_smoke flakes: ExitLines.jumps_of reads a null catalogue when room_id_checks opens the details window
## Goal and scope

Request: found by FEAT.670's gate, 2026-12-19 (not the user's report).
Outcome: hud_smoke passes every run. On the test machine, at main 12b86993ed, hud_smoke failed 1 run in 3, and 2 in 4 on
FEAT.670's branch. Each failure was `Invalid access to property or key 'layout' on a base object of type 'Nil'` at
`src/runtime/world/exit_lines.gd:439` (jumps_of: `_catalogue` is null). The call came from `room_dossier.gd:689` ways() <-
`map_explorer.gd:990` <- `info_bar.gd:588` write_details <- open_details <- `tests/hud_smoke.gd` room_id_checks (line ~366).
The failing runs stopped after 60 to 63 checks and took under 30 s; the passing runs took longer, so the cause is likely timing: details
open before ExitLines gets its catalogue.

## Acceptance

- Find which owner leaves ExitLines without a catalogue while the details window can be opened; fix it there, not with a null guard.
- hud_smoke passes ten runs in a row on the test machine.

## Handoff / resume

Updated: 2026-12-19
Next action: reproduce with repeated `tests/run_all.sh --no-cache hud_smoke` on the test machine.

## Independent review 2026-12-22 · ee41ff8aa2 · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: ee41ff8aa2
- verdict: land
- check: hud_smoke
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
