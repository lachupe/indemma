---
id: "FIX.1087"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1087 — A squeezed house's lid floats over its walls: MapRoof.fit() lifts it to clear the up way, which climbs a full storey (3917, 11532, 114395, 3898, 113256)
## Goal and scope

town_sides_smoke (map tier) is red on main 02b8384cac, run alone on the test machine 2026-12-11 and on the edit machine's b7 retest
(8b33bca5bd), verbatim:

- `Every town lid sits on its walls and over its rooms (5 do not): 114395 Guards' Office x0.71 ... gap 2.34 base 6.49 walls 4.14`,
  `3898 The Guild of Warriors x0.71 ... gap 2.51 base 6.66`, `3917 The Entrance of the Library x0.71 ... gap 2.51 base 6.66`,
  `11532 The Thirsty Ranger's Inn x0.71 ... gap 2.51 base 6.66`, `113256 General [space:cafe-francais] x0.75 ... gap 1.75 base 6.15 walls 4.40`.

A house the layout squeezes (lid y scale 0.707) has its bake-drawn walls at 2.93 room units (4.14 in the lid's units), but its lid
stands at 6.49-6.66. Owned path: src/runtime/rooms/map_roof.gd fit() (fact roof.numbers, owner map_roof.gd), and whatever decides
how high a squeezed house's up way climbs (the way's anchor, WayBuilder, from the bake's ways).

Fact and owner: roof.numbers (owner src/runtime/rooms/map_roof.gd); the up way's height is the ways' (not looked up yet).

## Acceptance

- Every town lid sits on its own walls (town_sides_smoke "Every town lid sits on its walls and over its rooms" at 0, no room
  list), and no up way pokes through a lid.

## Validation

town_sides_smoke by name, alone (map tier); buildings_smoke and lid_height_map_smoke stay as they are; tools/quick_gate.sh.

## Decisions and evidence

- Probe on main 02b8384cac (a scratch script reading each lid's fit inputs; log <storage>/jobs/b7r-probe3.log): no wall
  shell mesh is measured in these rooms (the bake draws the walls; RoomBuild.side() `top` 2.93). The lid is lifted by fit()'s
  Ground/Ascent term: the room's up way reaches 4.60 room units (3917, 11532) and 4.48 (114395), i.e. 6.51 / 6.34 in the lid's
  units, so the base 6.66 / 6.49 over walls 4.14. 3898 and 113256 not probed; the same numbers suggest the same class.
- Not FIX.710 (lids of a building with rooms at different heights: MapBuildings.by_height(), fixed; lid_height_map_smoke at 0),
  though FIX.1019's record calls these four "FIX.710's class". FIX.1019 noted the red on main before its branch.
- Design call, not a client one-liner: the squeezed house keeps a full storey's climb to the room above while its walls are
  lowered with its scale. Options: the up way scaled with the squeezed walls; the walls (and lid) of a house with an up way not
  lowered below the way; or the way passing through the lid into the room above (as an indoor stair does). Which one is the
  layout/ways owners' choice.

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: filed on fix/retest-b7-reds (no code change)
Implemented: nothing; filed with the probe's evidence.
Validation: town_sides_smoke alone on 02b8384cac: red, the same 5 lids (<storage>/jobs/b7r-town.log; notes <storage>/hunt/b7-reds-1211.md).
Next action: decide which of the three options holds, then fix at the owner.
Blockers / unverified: 3898 and 113256 not probed.
