---
id: "PERF.145"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.145 — Minimap room looks cost 0.27 ms a room on the main thread: after a relocation the tiles fill over up to 30 frames at the 8 ms slice
## Goal and scope

Request: found while working PERF.144 (the user, 2026-12-17: "File all as tickets, go one by one, though start with the
minimap!"; standing goal "I want everything to be loaded before we actually let player in").
Outcome: after a relocation the minimap's tiles for the arrival are drawn before or as the view shows, not over up to
30 frames. Measured (2026-12-17, test machine, warm): Minimap.look() costs 0.25-0.27 ms a room on the main thread
(Bree 117089: 384 rooms, 97 ms; forest 6321: 1,049 rooms, 288 ms), of it edges() 34 %, source.links() 27 %,
one_ways() 21 %, roads 14 %. make_tiles() spends its 8 ms slice a frame: 9-10 frames in Bree, 29-30 in the forest.
Options: cheaper looks (one read of a room's exits and secrets per look instead of per side and per neighbour), looks
worked out where the catalogue is not written (a relocation hold, study row 5), or both.
Depends on: none. Related: PERF.144.
Constraints: tests guard rules; no main-thread pause allowance; pan and zoom (fix/minimap-slow-1216) not slower.

Fact and owner: minimap.cell (src/runtime/hud/minimap_source.gd) for the grid; the looks are Minimap's.

## Acceptance

- After a relocation to 117089 and to 6321 the arrival's minimap tiles are complete within 3 frames of the view
  showing, and no frame spends more than 9 ms in `minimap`.
- Regression: tools/minimap_probe.gd pan and zoom no slower than main; minimap_smoke and minimap_lines_smoke pass.

## Validation

<to be routed when the work starts>

## Decisions and evidence

Numbers: `<storage>/loading-1216/minimap.md`.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: none
Validation: none
Next action: choose between cheaper looks and a relocation hold.
Blockers / unverified: none
