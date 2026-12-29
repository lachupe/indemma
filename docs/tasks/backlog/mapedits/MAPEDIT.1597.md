---
id: "MAPEDIT.1597"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "The Illusionist\u2019s House, laboratory, library and hidden shelves read as two storeys. Retain the hidden entrances, stair, concealed niche and library door, roof walks and dungeon link."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
stage: "handed-over"
branch: "mapedit/tharbad-inn-29"
worktree: "mume3d-tharbad-inn-29"
stage_note: "Combined Tharbad branch. Verify after bake per <storage>/topics/tharbad-29/postbake.md. Illusionist roof, 30 cm west jetty and descent, hidden doors, niche, turnback."
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-inn-29", "branch": "mapedit/tharbad-inn-29", "started": "2026-12-29T09:12:20Z"}
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
review: {"reviewer": "secondtown29-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "9ac244c13505", "verdict": "land", "check": ["test_roof_walk.py", "test_plots.py", "test_specs_apply.py"], "remaining": "Post-bake inspection. Illusionist roof, 30 cm west jetty and descent, hidden doors, niche, turnback.", "source": "storage/topics/tharbad-29/second-town29.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f"}
---

# MAPEDIT.1597 — Tharbad — Illusionist’s House, laboratory and hidden shelves

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
## Acceptance

- The Illusionist’s House, laboratory, library and hidden shelves read as two storeys. Retain the hidden entrances, stair, concealed niche and library door, roof walks and dungeon link.

## Validation

Capture rooms: 11493, 11494, 11495, 11496, 11528, 11583, 11582, 11542
Inspect the whole rooms and approaches after bake.

## Edit and acceptance

House kit Rivendell baec83e87321 requested “the Illusionist's House 11493–96 as a distinct two-storey grouping preserving exits and niche”. Use the 224-room reread and audit the roof and supports first. User “Yes, move the staircase into the city. Sewers start N D. Keep going through the plan.”
Undo by reverting the ticket change.

## Independent review 2026-12-29 · e443d4f385c1 · illusionreview-codex

- reviewer: illusionreview-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: e443d4f385c1
- verdict: land
- check: test_plots.py, test_specs_apply.py
- remaining: Check west jetty above Old Tower Street, roof descent, stair, concealed openings, one-way link and niche after bake.
- source: storage/topics/tharbad-29/illusion-review1.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f

## Independent review 2026-12-29 · 9ac244c13505 · secondtown29-codex

- reviewer: secondtown29-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 9ac244c13505
- verdict: land
- check: test_roof_walk.py, test_plots.py, test_specs_apply.py
- remaining: Post-bake inspection. Illusionist roof, 30 cm west jetty and descent, hidden doors, niche, turnback.
- source: storage/topics/tharbad-29/second-town29.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f
