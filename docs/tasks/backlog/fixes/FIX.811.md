---
id: "FIX.811"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.811 — terrain.class: one owner for the terrain's class (walled, built or dug, plate, who draws a room); the 25 copies the room.sky forbid still knows
## Goal and scope

FIX.800 step 5 (chore/sky-bake-800) moved every copy that asks the SKY to SkyRule / bake/sky.py. The `room.sky` forbid (a tuple
holding INDOORS with TUNNEL or CAVERN) still knows 25 files, because they ask other questions. Each is listed here with what
deletes it, so that every known copy names its removal (triage: <storage>/sky-800/TRIAGE.md).

Fact and owner: new `terrain.class`, owner to be SkyRule's neighbour in src/shared/map (one table: walled, built or dug, plate,
dug room), with a Python mirror and a parity fixture like terrain_sky (tests/fixtures/parity/).

### A. Not deciders: narrow the forbid pattern or allow them (no code change)
- src/runtime/rooms/map_room_view.gd COLORS and tools/found_gd/ground/ground_model.gd COLOURS (a mirror pair of colours by terrain: their own row)
- tools/found_gd/ground/ground_edges.gd TYPES; tools/mm2_xml.py TERRAIN (the format's list)

### C. The terrain's class -> `terrain.class`
- walled: tools/found_gd/rooms/complex_rule.gd WALLED, tools/found_gd/rooms/room_props.gd BUILT, tools/place_culture.py WALLED_TERRAINS, tools/room_notes.py WALLED
- built or dug: bake/settle.py BUILT_OR_DUG, src/shared/map/map_layout.gd BUILT_OR_DUG, bake/story.py STORY_INDOOR + DIP_TERRAIN,
  bake/side_checks.py BUILT_TERRAIN, bake/surface_io.py BUILT_TERRAINS, tools/separator_audit.py INDOOR, tools/props_flag_sets.py ROOFED (holds CITY)
- plate: bake/surface_plates.py, bake/side_compose.py, bake/ground/ground_height.gd PLATE_TERRAINS, tools/kit_census.gd PLATE
- single questions: bake/cover_stage.py NO_CROP, bake/readings_sides.py NO_BANK_TERRAIN + NOT_OPEN + TOWN_TERRAIN, bake/closed_sides.py
  SOLID_ACROSS, bake/side_facts.py NO_MASS_BESIDE, tools/found_gd/layout/space_entries.gd SIDE_DOOR_TERRAINS
- who draws a room: bake/cave_shell/rooms.py CAVE_TERRAINS (also read by tools/materials_census.py, cavern_space.py, cave_owner_census.py).
  Asking the sky instead would move 299 of 8,996 frame rooms between the cave shell and the builder (kitless CITY rooms under
  rock to natural shell, e.g. 95771 A Short Hall, 97484 A Simple Livingroom; 103784 A Deep Hole the other way): a design call
  with a bake and pictures, decided here, not in FIX.800 step 5.

Not here: the water question (room.water, sweep S3; its row's allow list needs correcting, coordinator 2026-12-02).

## Acceptance

- Every file above either asks the terrain.class owner or is allowed as a non-decider; the room.sky forbid's `known` is empty.
- Parity fixture holds the Python mirror to the owner.
- The cave-shell owner change, if made, lists its rooms and rides a package bake with pictures.

## Validation

tools/facts.py check; tests.test_fact_owners; the parity test and smoke; the package bake for the bake copies.

Named checks: tests/test_fact_owners.py asserts that the room.sky forbid's `known` list is empty and every terrain.class asker is the owner or an allowed non-decider; the parity fixture holds the Python mirror to the owner.

## Decisions and evidence

- FIX.800 step 5 hand-over, 2026-12-02; <storage>/sky-800/changes-5b.md (cave_shell section).

## Handoff / resume

Updated: 2026-12-02 (CET)
Commit: none
Implemented: filed
Validation: none
Next action: after FIX.800 step 5 lands
Blockers / unverified: none

## State 2026-12-17 (old-bugs batch 15)

Re-read against main df13338e84. Still open: there is no `terrain.class` row (`tools/facts.py who terrain.class`: none), and the
room.sky forbid still lists 23 known files: bake/cave_shell/rooms.py, bake/side_plan/closed_sides.py, bake/surface/cover_stage.py,
bake/inputs/readings_sides.py, bake/side_pieces/hold_proofs.py, bake/side_pieces/side_compose.py, bake/side_plan/side_facts.py,
bake/land/story.py, bake/surface/surface_io.py, bake/surface/surface_plates.py, tools/found_gd/rooms/complex_rule.gd,
src/shared/map/height/ground_height.gd, src/shared/map/map_layout.gd, tools/found_gd/rooms/room_props.gd,
tools/found_gd/layout/space_entries.gd, tools/mm2_xml.py, tools/place_culture.py, tools/room_notes.py,
bake/tools/separator_audit.py, src/shared/map/height/ground_kinds.gd, bake/room_rules/room_facts/look.py, sky.py, water.py.
Since filing, the A-list colour/edge tables (map_room_view, ground_model, ground_edges) and kit_census left the list; hold_proofs,
ground_kinds and the three room_facts files joined it (the bake split moved files). Most remaining copies are bake inputs
(a package bake), and the cave-shell question (299 of 8,996 frame rooms move between cave shell and builder) is the user's
design call recorded in the ticket. No fix branch in this batch: the next slice is the terrain.class row with its owner in
src/shared/map (SkyRule itself lives in tools/found_gd/rooms/sky_rule.gd), its Python mirror and parity fixture, then the C copies moved one group at a time (walled,
built-or-dug, plate), each with a package bake.

## 2026-12-20 Terrain classes

Pushed fix/terrain-class-811 @ 443c74ff2736843055e92fb6887b28032e380788. Shared vocabulary for town, plate, walls, built or dug and cave eligibility. Preserves existing decisions. 106 tests passed, facts check clean (452 rows), independent LAND on final revision. terrain811gate covers earlier code only. Final gate held under board freeze 7c6cc152a5c0. Resume after clearance before landing.

## Audit against git 2026-12-27

Checked against git: 0e31ab8ba1 (fix/terrain-class-811) is part of origin/main da3e28cd31, so the stage package was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays needs-verification: its acceptance is still to be judged. Its last stage note was: Queued for 13:00 CET on 2026-12-21. Keep the terrain classification branch separate per landing_kind.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
