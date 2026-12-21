---
id: "FEAT.199"
kind: "feature"
status: "open"
priority: "P2"
area: "runtime"
renamed_from: []
owner: "unassigned"
---

# FEAT.199 — Zooming out: what the 1.3M primitives are, and LOD for the rooms' batches and the distant map

Area: runtime: the rooms' batches (map_horizon.gd), the distant map, horizon_view.gd
Depends on: none
Owner: unassigned

## Goal and scope

Zooming out triples what is drawn besides the land: draw calls 395 -> 1247 and primitives 0.4M -> 1.3M from orbit 40 to
500 at 104303 (arch, world_capture --baseline, land hidden: 0.2M -> 1.05M). The user, 2026-11-04: "Shall we improve on
LOD handling the amount of primitives?"

First a census: per layer (rooms' batches, the miniatures, props and dressing, trees of the forest band, the distant
map, the horizon) the primitives and draw calls at four zoom levels, with --hide. Then LOD where it pays: far rooms as
the flat batch only, dressing and props by visibility range, trees as crown masses or none past a distance.

## Acceptance

- A census table per layer and zoom in the record before any change.
- Zoomed out (orbit 500 and 1500) the primitives at most half of today's, with the near view unchanged.

## Validation

world_capture zoom series with --hide per layer on arch; the ThinkPad measurement with FEAT.198's.

## Decisions and evidence

Study 2026-11-04 (ThinkPad): storage/edge-continuity/STUDY.md beside the checkout on arch, with the off-screen captures cap/all, cap/nodistant (River Lhun 104303), zoom/ (four zoom levels with --baseline), river_gaps.json and river_ends.json. Linked: MAPEDIT.212 (the Lhun's edge).

## Handoff / resume

Updated: 2026-11-04 CET
Commit: none (record only)
Implemented: none
Validation: none
Next action: the census (Sonnet, about 2 h)
Blockers / unverified: none

## Refresh 2026-12-22

The numbers of 2026-11-04 are older than the tiles from the bake: FEAT.655 (all side tiles kept, 881bebc593) and FEAT.664 (the world prepared at start, 93254969d9). Count again before any change.
