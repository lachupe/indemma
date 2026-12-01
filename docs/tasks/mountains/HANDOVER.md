# Mountains, plains and ways: where the work stands (resume here)

Updated 2026-10-22 by mume-00 (the desktop session that owns bake/*). The user's original ask (2026-10-21/22): the
mountains looked like "prominent hills"; wanted pointy tops, green below, snow above, grey rock texture, edges and
crevices. Then: plains and sparse forests "quite lame" -> textured ground ("absolutely, more of that!"); ladders and
stairs overused -> more kinds of ways. Read docs/tasks/agent-efficiency/PLAN.md first: how to work without the token
explosion of 2026-10-22 (one problem per worker, Sonnet by default, map tier once at hand-over, never the fast tier for
a bake-only change).

## Landed on main

- FEAT.86 mountain surface (src/runtime/world/shaders/mountain_surface.gdshaderinc): triplanar rock, strata, snow by
  prominence; FEAT.87 mountain shape (bake/mountain.py): the mountain share by height over the valley floor and
  area, ridged relief, erosion, cliffs (always on), rock masses instead of haystack domes, SKIRT (the relief never
  undercuts a room's rect); bake/doors.py (one door API; hold() keeps each threshold at its room's floor).
- docs/tasks/terrain-textures/PLAN.md and SHADER-DESIGN.md (grounds as data: layers plus a table, not shader branches).

## Handed over 2026-10-22 (docs/tasks/thinkpad-queue/TASK.md, queue items 6-8)

- **terrain/ledges-pits** (queue item 6): ledges back in the release bake, the pits fix and the square-lake rule (a
  lake's water and banks are never filled or raised; mountain.py lake_reach()). Trial release ok, 26 of 42 ledges,
  map tier 135 of 139 (reds explained in the queue item). The square lake is NOT checked by eye: compare
  storage/tmp/pits-fix3/valley-lake-cmp.png (the regression) with a capture of the same framing on the release.

- **terrain/plains** (queue item 7): lands after `tools/store.sh push --only=ground`.
- **Sea mask** (queue item 8): the release bake drops the Gulf of Lhun from the sea; mine to fix (bake).

## Open, not started (tickets; pick one at a time, price it first)

1. **Marsh and water patches.** The user: marshes "looked much better before"; water shows strongly different-looking
   patches (valley-range views). Cause unknown; an investigation was started and stopped. Start by bisecting: main
   before FEAT.87 vs after, and terrain/plains on vs `MUME_GROUND_SURFACE=off`, at the same view.
2. **Plains follow-ups.** A straight-edged smooth patch on a trail view (likely a room floor still drawn by the old
   shader); marsh and shore grounds weak.
3. **Spikier mountains by the trails (bake round 4).** Approved by the user ("sounds good"); not started. Land change:
   the map tier once on the trial bake at hand-over.
4. **Ways: more kinds than ladders and stairs.** About 87% of the ways over the ground are ladders. Study and proposal in
   WAYS-VARIETY.md (this folder), approved by the user with one correction: "Zigzag was supposed to be walkable."
   A look under each kind chosen by hand, then the room's words, then slope, then culture, then a seeded pick per pair.
   Licences first for any new models.
5. **Step-5 bake readers on portals[]** (after the pits fix lands): bake/story.py and room_heights.py read
   portals[]; proof: surface_entrances byte-identical (1329 entrances, a89dc22e1f9f).
6. **Land clutter (grass and flowers), PARKED** by the user: branch world/land-clutter, record FEAT.90 there. Step 0:
   renumber, FEAT.90 is taken on main.
7. **Two reds shared with main** on trial bakes: height_invariants_smoke (release mode compares a trial census with
   data/world's grid; run directly it finds nothing off) and great_gates_smoke (gate 16350 north 67.9-67.97 vs 68.02
   needed). Need a ruling: a test fix or a bake fix.

## Where things are

- Trial bakes, logs, captures: storage/tmp/pits-fix3/, storage/tmp/ledges-pits/ (beside the checkouts).
- Phone page of screenshots (the user's): https://claude.ai/artifact/91ELTUfYdGomJsnDDTz35f
- Cleanup owed: storage/tmp/mountain-r2 and the poc-mountain-* folders (scratch of rounds 1-2).
