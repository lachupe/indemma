---
id: "FIX.1374"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "AGY mapedits+fixes"
verification: {"scenario": "Made-up land beyond the last row of rooms has no flat plate wider than half a cell beside a riser over 1.0"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
review: {"reviewer": "2e95ccff-51ec-40a7-bf52-032782e903d8", "model": "inherit", "day": "2026-12-27", "sha": "8db4b36ffd", "verdict": "land", "check": ["test_coarse_bodies.py"], "source": "storage/reviews/FIX.1374-MAPEDIT.502-8db4b36ffd.md", "topic": {}, "recorded_by": "a9a91e17-df8f-46ad-abdc-539d15cf2989"}
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "AGY mapedits+fixes", "Mapedit orphans", "Mapedits", "a9a91e17-df8f-46ad-abdc-539d15cf2989"]
stage: "handed-over"
branch: "fix/1374-north-border-hills-1227@8db4b36ffd"
worktree: "mume3d-fix-1374"
stage_note: "Landing gate passed; needs bake steps 5, 7, 7c, 7s, 8f"
assignment: {"session": "a9a91e17-df8f-46ad-abdc-539d15cf2989", "name": "AGY mapedits+fixes", "machine": "archalpha", "worktree": "mume3d-fix-1374", "branch": "fix/1374-north-border-hills-1227@8db4b36ffd", "started": "2026-12-27T09:50:34Z"}
---

# FIX.1374 — The hills beyond the map's north edge are flat plates, two to three cells away from the last rooms
## Goal and scope

Request, the user's words:

- MAPEDIT.502, 2026-11-07, 5370 Abandoned Farm:
  > the hill here, to the north. They look real strange with this stone pieces, which look like they were molded. And worst thing is - the hills fit the map, they twist following the norther endge, but they stand about one or two rooms too far to the north. Why?

Outcome:

First step: write out the coarse surface after each land stage for x 264 to 275, y -73 to -67, and name the stage where the plates appear. Then decide the change.

Area: land / border. Priority: the hills look moulded along a whole edge.

### Symptom

The farm row (y -74) lies at 3.9 and the free cells y -73 and -72 at 4.1 to 4.8. The hill's foot is at y -71.5. Its tops are plates of one height, 16 to 22, about a cell wide.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Not identified. The coarse grid already holds the plates, so the fine stage did not make them (measured).
- Inferred: the land with no rooms is written cell by cell and never blended.

## Acceptance

- Made-up case: land beyond the last row of rooms has no flat plate wider than half a cell beside a riser over 1.0.
- The hill north of 5370 starts at the last row of rooms. 5323 north, the same blocks, is better too.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
m502:5370:eyes:0
border-hills-2:5323:eyes:0
```

## Decisions and evidence

- Map edits: MAPEDIT.502
- FIX.607 (done; land in a room's own cell).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Finding 2026-12-23 (Mapedits)

Diagnosis (worker, 2026-12-23) with Bake's agreement. Stage: the coarse bodies pass, a border ridge from land_records() in bake/coarse_plan/coarse_bodies.py, rasterised by bake/surface/surface_window.py. Not the heightmap, not bake/land. Part A (this ticket, after tonight's bake, from main): clear_of() keeps 3 cells clear on an exit side even when a mapped room is next door, so the hill north of 5370 starts at y -72. Rule: no clearance on an exit side whose next cell holds a mapped room. List every coarse body that moves; check that no hill then stands on a way or in a room's cell. Part B (own ticket and commit, not holding A back): each room's strip has its own crest, so the top is one flat level per column; neighbouring strips should share crest heights along the ridge. Before/after picture on a trial surface and the user's look come before a bake.

## 2026-12-27

Released by the mapedit-orphans session, not started. Branch fix/me1223-paint-hills is not on origin and no commit for this ticket exists. Next step: Part A as diagnosed 2026-12-23 (clear_of in bake/coarse_plan/coarse_bodies.py), from a session that can bake it.

## Note 2026-12-27

Bake-rules part 8 summary for fix/1374-north-border-hills-1227 @ a3a60e509e: Keep no exit clearance into mapped rooms and share unmapped ridge crests clear_of() kept EXIT_GAP_DEEP (3 cells) clear on every exit side even when a mapped room occupied the next cell on the same storey, pushing border hills two cells past the last row of rooms (5370 and 5323 stayed flat to y -72 instead of rising from y -73.5). Skip exit clearance when the next cell on that storey already holds a mapped room; its own skirt keeps it clear. join_crests() ran only on border=True ridges, leaving edge=True escarpments (84/815) and unmapped plain ridges/escarpments (337/815) with flat plates wider than half a cell beside risers over 1.0. Share crests across all unmapped land body strips ("lengths" in rec, 519/815 ridges; mapped 0.75-cell strips stay unjoined). Moved bodies on the real map (read-only): 890/1494 strips across 333/815 ridge records (332 unique IDs): border:ridge 98/98, edge:escarpment 79/84, plain:ridge 92/308, plain:escarpment 62/325, mapped:escarpment 2/296. Safety: 0 mapped room cells and 0 open-side exits lifted (>0.5 increased). Hand-over (bake-rules part 8): - Steps woken: 5 (coarse_bodies.py) and downstream readers of changed land/cut tiles (6e..11); 5h and earlier unchanged. - Outputs equal: 5h and earlier, edges.json.gz coarse marks, masses.json, and the 604/1494 strips (482/815 ridge records) whose raster is unchanged. - Outputs changed: height_fine.bin, height.bin, cuts.bin (lips read avoid and across), faces.bin, surface.json, and downstream land/side/far outputs for the 333 moved ridge records (890 strips) and 424 ridges gaining across. Fixes: FIX.1374 Root: MAPEDIT.502 Changelog: Hills and cliffs along the map's edges now start right at the last row of rooms and share continuous crests without flat steps.

## Independent review 2026-12-27 · a3a60e509e · 2e95ccff-51ec-40a7-bf52-032782e903d8

- reviewer: 2e95ccff-51ec-40a7-bf52-032782e903d8
- model: inherit
- day: 2026-12-27
- sha: a3a60e509e
- verdict: land
- check: test_coarse_bodies.py
- source: storage/reviews/FIX.1374-MAPEDIT.502-a3a60e509e.md
- recorded_by: unregistered

## Independent review 2026-12-27 · 8db4b36ffd · 2e95ccff-51ec-40a7-bf52-032782e903d8

- reviewer: 2e95ccff-51ec-40a7-bf52-032782e903d8
- model: inherit
- day: 2026-12-27
- sha: 8db4b36ffd
- verdict: land
- check: test_coarse_bodies.py
- source: storage/reviews/FIX.1374-MAPEDIT.502-8db4b36ffd.md
- recorded_by: a9a91e17-df8f-46ad-abdc-539d15cf2989
