---
id: "FIX.227"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.227"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.227 — The Gulf's fishing hamlet (8 rooms) is one portal house at River Mouth 110714: not readable as a village, its ways in not seen
## Goal and scope

The user, 2026-10-16, with a screenshot near Low Rise (110631) at the Gulf of Lhun: "The nice house here is a small
village, which has entrances from the south, east and west. None are visible, it is not even clear that this is a
village. So, how can we fix understandable entrances for miniatures or instances? Use proper icon? May be just make
it a miniature?" The user's answer: fix it, as a miniature.
The place: the fishing hamlet north of Low Rise, eight rooms (Cobblestone Street 110560/110562, Ancient Trees
110561, The Wavecrest Tavern 110566, Well-kept House 110630, Fish Shop 110638, Broad Pier 110637, Narrow Pier
110713; MMapper cells around x 49..52, y -96..-94). data/overlays/found.json has it as `bake/spaces/compact:110714`,
display `portal`, a one-cell footprint anchored at River Mouth 110714 (WATER, 52,-87). It is drawn as one stand-in
house by the river bridge.
Wanted: the hamlet as one village miniature, per the standing rule (a village is one miniature with at most one
nested space): its streets, tavern, houses, shop and piers readable, and each way in from the south, east and west
a visible opening or path you walk through (doors drawn close are walkable). Then record the general answer for
other squeezed villages and portals: visible entrances, no arrows.

## Acceptance

- The hamlet reads as a small fishing village with piers from the play camera; its ways in (south, east, west)
  are seen and walked through; no arrow for them.
- found.json changes go through the designated writer's refresh (r4-found-layer.md), not by hand.
- The user's look.

## Validation

A focused smoke (the hamlet a miniature; its entrances on the named sides; arrows 0), tools/quick_gate.sh with
the touched smokes, the found refresh's checks; the user's look.

## Decisions and evidence

Filed by the coordinator 2026-10-16. Same area as MAPEDIT.6 (the Shallow Gulf's wreck) and FIX.69/FIX.78 (the
Gulf's shore and the Havens block).

## Handoff / resume

Updated: 2026-10-16 (Europe/Riga)
Commit: branch claude/mapedits-1016-gulf-tharbad (worktree /home/db/mume/mume3d-mapedits-1016), the batch FIX.227,
MAPEDIT.6, 38, 39, 40; shared handoff /home/db/.config/Claude/side-session-notes/local_c4a5e84c-09bb-4ee5-9e9b-8673c05f7e45/mapedits-1016-handoff-2026-10-16.md
Implemented: the hamlet's rule space compact:fp:5ce2548224dd (anchor River Mouth 110714 south to Broad Pier 110637) is
display `miniature` instead of FIX.63's `portal` (tools/place_by_hand/lhun_village_bridge.json; the bridge's removal
kept). Its fit stays the one cell 52,-88 at a quarter scale; two hand lines in its frame make its box 4x4 so each way in
reaches its side: Cobblestone Street 110562 two cells wide (49..50,-95) out to the west edge, Ancient Trees 110561 three
cells deep (51,-97..-95, "a large grassy area") down to the south edge. Result in the world: west 110562 meets Sandy
Beach 110563, south 110561 meets Low Rise 110631, east 110560 meets the Narrow Stone Bridge 110559, north Broad Pier
110637 meets River Mouth 110714; the piers on the north row by the river, the tavern and house north of the green and
street, the fish shop south of the west street.
Undo: revert this ticket's hunk of tools/place_by_hand/lhun_village_bridge.json (display portal, the two room lines) and
apply the spec again; it restores the one-cell portal house and the rooms at MMapper's cells in the space's frame.
Validation: tests/gulf_tharbad_mapedits_smoke.gd (the miniature of eight rooms in the cell, the four ways meet:
ExitLines.jump), tests/havens_block_smoke.gd updated (the village a miniature of eight rooms, no bridge), the batch
quick gate (verdict in the shared handoff).
Next action: the user's look (docs/revision.md); then the found refresh by the designated writer (pending).
Blockers / unverified: not seen. The Narrow Pier's way down to Shallow Shoreline (110704, the cell 51,-87 north-west)
does not meet, as before (an arrow, unchanged: the pier would have to reach out of the cell). The Narrow Pier's
reading has a sea edge on its south side, where the widened street now lies beside it. The general answer for other
squeezed villages and portals (visible entrances, no arrows) is the standing decision; no new rule was made here.
Proposed TODO / changelog text: FIX.227: the Gulf of Lhun's fishing hamlet north of Low Rise is a village miniature in
its cell, no longer one stand-in house: its streets, green, tavern, house, fish shop and piers drawn small, and its ways
in from the south, west, east and north walked through; the user's look remains.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
