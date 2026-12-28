---
id: "FIX.2130"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A two-target exit in a made-up map reads"}
topic_plan: "self"
fast_check: "a fixture case in a smoke"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "d1a1416a2d70 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "24dbc05b1cb5", "verdict": "land", "check": ["baked_fixture_smoke"], "source": "storage/bugfixing-ten-1227/review-2130.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "d1a1416a2d70 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2130 — Test maps with a two-target exit fail with an unreadable edge table
## Goal and scope

Found by the PERF.235 worker, 2026-12-28, while building a test map: an exit leading to two rooms made the fixture answer "the made-up map's edge table cannot be read". The case was then built differently.
Outcome: find out whether the test helper or the reader of baked edges is at fault, and fix that one. No change to how the game draws exits unless the reader is wrong.

The message comes from `tools/lib/baked_fixture.gd` (`_ways`), so the helper is the first suspect. Not confirmed. `tests/minimap_source_smoke.gd` has a working two-target exit (room 5 west to 4 and 6); compare with a map where it fails.

## Acceptance

- A made-up map with an exit to two rooms gives a readable edge table, or the helper names the unsupported input.
- The cause is written down here, and says whether real maps can be affected.

## Validation

- Fast check: a fixture case with a two-target exit in a smoke that uses `BakedFixture`.

## Decisions and evidence

storage/topics/room-data-1227/235.md and review-235.md (finding 3).

2026-12-28: edge_kinds_smoke bakes a two-target exit (92 east to 93 and 94) through BakedFixture.ways and is green on the rented machine at 98b4477fac, so such exits work and real maps are not affected. PERF.235's failing map and its log are gone; what made its first edge run fail is not known.
Fault found by reading: _edge_folder() settles the folder of a failed edge run into the cache under its key; a later good run cannot rename over it and is thrown away, so the message repeats without the Python error. That is what this ticket now fixes.

## Handoff / resume

Updated: 2026-12-28 CET
Commit: branch fix/bugfixing-ten-nobake-1228
Implemented: cached() and settle() in tools/lib/baked_fixture.gd keep no failed run and return Python's own error; two-target exits themselves work (edge_kinds_smoke green)
Validation: baked_fixture_smoke, floor_pictures_smoke, roof_dome_smoke, edge_kinds_smoke green. The last commit (wrong file name in a check, whole_world() made public) came after the review. Logs: storage/bugfixing-ten-1227/.
Next action: land
Blockers / unverified: the first failure seen in PERF.235 stays unexplained; a broken small-world folder is not replaced

## Independent review 2026-12-28 · 24dbc05b1cb5 · Opus reviewer (independent, read only)

- reviewer: Opus reviewer (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 24dbc05b1cb5
- verdict: land
- check: baked_fixture_smoke
- source: storage/bugfixing-ten-1227/review-2130.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
