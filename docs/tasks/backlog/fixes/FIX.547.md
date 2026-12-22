---
id: "FIX.547"
kind: "fix"
status: "done"
priority: "P2"
area: "bake/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FIX.547 — Rocks in the marshes
## Goal and scope

The user, 2026-11-16 23:00 (via the coordinator): "rocks in the marshes". Marshes get marsh things (reeds, pools, tussocks); rock only
where a marsh room's own words say stone or rock, or the land drops. Owned: bake/marsh.py (the one marsh rule), bake/side_compose.py,
bake/coarse_bodies.py (world["marsh"]), bake/words.py (MARSH_ROOM), tools/found_gd/ground/ground_edges.gd, src/runtime/rooms/terrain_dressing.gd.

## Acceptance

- No row or ring of stones along a marsh room's openings; no rock or stone-wall kind on a marsh's closed side without rock words or a drop.
- No strewn stones on a marsh's floor (a stone its words name is the features' own).
- Rule tests: tests/test_side_compose.py test_a_marsh_side_is_reeds_and_pools_not_rock, tests/test_marsh.py MarshRooms.

## Validation

Sides-only preview (no --verify) with captures; quick_gate once. NEEDS BAKE (sides and land: heights.json `marsh_land`).

## Decisions and evidence

Which rooms are marshes (bake/marsh.py marsh_rooms(), new): a SHALLOW room of marshiness 0.5 or more (as before), and a FIELD, FOREST,
BRUSH or HILLS room named for a marsh (words.MARSH_ROOM, not a neighbour named by direction). 657 outdoor marsh rooms; 235 of them are
not SHALLOW (Soggy Plains 4775 is FIELD). MARSH_ROOM gains soggy|sodden|waterlogged (Soggy Plains matched nothing).

Where the rock came from:
- The biggest: every opening between SHALLOW rooms got a `shore` enclosure, laid as a row of stones (bake/side_pieces.py SPEC shore:
  mesh "stone"), so each marsh room stood in a ring of stones (12582 Swampy Bushes, 15885 Wet Field). Now a marsh's water enclosure is
  reeds (enclosure_kind()): 759 openings.
- Closed sides: 93 outdoor marsh rooms had rock or stone-wall kinds (cliff_face 21 main + 22 enclosures, drystone 14, ruined wall 10,
  ledge, boulder_field, crevice), 66 of them with no stone, rock or wall word; a FIELD marsh took the fields' stone walls. Now a marsh
  side drops them (MARSH_GIVE_WAY) unless a marsh room's words say rock (ROCK_WORDS) or the drop asks; it gets reed_bed 3 and marsh_pool 2;
  its fallbacks are reeds and pools (MARSH_FALLBACKS); a run's rock secondary skips it; an opening's rock or wall family turns to reeds.
- The floor: a SHALLOW room strewed 1-7 water stones (fewer the marshier), a marsh-named field or scrub its stony variant, a wood 1-3
  rocks. Now TerrainDressing drops its rocks on a marsh (GroundEdges.is_marsh(): marshiness or heights.json `marsh_land`), as on a
  boulder's top; words' stones (FeatureDressing) stay.
Not the cause: boulder-wall kits (2 outdoor marsh sides; the rest are cave marshes).
heights.json `marsh_land` is written by marsh.with_marshiness() in the land step (tools/planes_faces_stage.py); the preview wrote it
into its own heights.json by hand.

Pictures (off screen, arch): storage/tmp/ribbons/b3 (release) vs a4 (this branch): 4775, 12582, 15885, 101510.

## Handoff / resume

Updated: 2026-11-16 CET
Commit: branch fix/separators-marsh (on fix/ground-ribbons)
Implemented: as above
Validation: test_side_compose, test_marsh, test_coarse_bodies, test_side_kinds; quick_gate (see the hand-over)
Next action: land with the package (sides + land bake)
Blockers / unverified: none known
