---
id: "FIX.519"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-17"
---

# FIX.519 — Instance rooms with no ground: census of every instance room, every class fixed at its source
## Goal and scope

The user: instances show no ground under their rooms. Census of every instance room as the game draws it (tools/instance_ground_census.gd with tools/lib/ground_seen.gd: the game goes to each frame storey, measures the visible triangles under 5 points of each room).

## Acceptance

- Rooms of water in frames with a land show water and a floor (census "dry" 65 -> 0).
- Contract: tests/instance_floors_smoke.gd check_water_rooms over any map (a room of water whose floor the land hides stands in its own body, its sheet at its floor).

## Validation

frame_land_made_up_smoke (check_body_surface, sheet_of); instance_floors_smoke; quick_gate; preview capture 5406, 13377, 21972 before/after.

## Decisions and evidence

Census before (arch:~/mume/storage/instance-grounds-2026-11-14/before.jsonl, 64fe0cedb without the fix): 8676 instance rooms; ok 8477, dry 65, none 93, not entered 41, covered 0 (FIX.504 landed).
- dry 65 (the real class, all WATER/SHALLOW/RAPIDS/UNDERWATER in frames with a land: Tharbad catacombs and Greyflood, Emyn-nu-Fuin morass, Grey Havens ponds, Rivendell Bruinen, Ost-in-Edhil, Lorien, Angmar...). Cause: FrameLandFile.sheet_room() hides a water room's own floor and water whenever ANY body lies at its middle; (a) the body sheet drawn instead uses water_surface.gdshader's see-through veil that clears round the character, so the pool reads as a pit with its dark bed (before capture 5406); (b) the land keeps one body a column, the lowest room's, so a flooded room under a pool or a river over a lower one (13377, 60183, 21972) lost both. Fix (uncommitted work of the first worker, now committed as WIP): sheet_of() = the room's OWN body only; body sheets get `body` = 1 (near opaque, no clearing). Bodies over the shown storey have no sheet (FrameLand.sheet_shown), so rooms under a lake are not hidden.
- none 93: mostly not a ground defect of the measure's kind: bridges, piers, jetties, boats, drawbridge (the floor is a prop, which the measure does not count), Moria shafts (Endless Stair, Durin's Chimney, Roin's Scar: 41), Rope Bridge flets. Open: house interiors measured from another room (Hobbiton 6, Dunlending huts 5, 14146, 13970, 3145, 18800/18801, 117950): probe3 (direct visit) was running at the pause, log arch:~/mume/storage/instance-grounds-2026-11-14/probe3.log.
- not entered 41: request_room refused (deathtraps), no ground question.

## Handoff / resume

Updated: 2026-11-16 (Europe/Berlin)
State: gated on fix/instance-grounds; client-only (stale.py: nothing to bake).
Census after (arch:~/mume/storage/instance-grounds-2026-11-16/after.jsonl, store map, branch head): 8676 instance rooms; ok 8560, dry 0, none 75, not entered 41, covered 0. First pass (before the census change below, after-pass1.jsonl): ok 8540, dry 0, none 95.
- dry 65 -> 0: sheet_of + the body sheet's `body` look (see Decisions).
- House interiors (Hobbiton 6, Dunlending huts, 14146, 13970, 3145, 18800/18801, 117950; the Dunland camp 12855-12858): not a ground defect. Gone to directly, every one is "ok" with its own TerrainSurface (arch:~/mume/storage/jobs/ig-interiors.log, ig-hobbit2.log); "none" came from measuring them from a room outside, where a house's or smial's inside is rightly not drawn. Fixed in the measure: the census now goes to any room itself that is not "ok" when seen from another room (20 rooms left "none").
- none 75 left: floors that are props (bridges, piers, jetties, boats, ferry, flets, Rope Bridge, Plank) and Moria shafts/stairs (Endless Stair, Durin's Chimney, Roin's Scar, Mahal's Wells). Open, not checked one by one: 96669/96671 Hall of Flame, 96685 Great Hall (Moria -9), 13368 Candescence Hall, 37417 Mines of Khulakal, 37440-37442 Khoin's Traverse, 120132 Wet Cavern, 122083 Dark Tunnel, 112622/113368 Column Hall landings: a follow-up if the user sees them.
- Pictures (off screen, no bake): arch:~/mume/storage/tmp/preview-mume3d-instgrounds/capture (5406 pool water shown, 13377, 21972, Dunland 12855/12858 floors). Seen in passing, not this fix: 5406 has a dark flat L-shaped patch of the frame's Land mesh (palette shader) north-west of the pool.
- Smokes: instance_floors_smoke (267 rooms of water in frames with a land, 64 drawn by their body's sheet, 0 wrong), frame_land_made_up_smoke (it did not parse on main: a local `kind` shadowed the parameter; renamed).
- Unverified still: whether the opaque body sheet hides swimmers in a body's own UNDERWATER room (none found in the census).
