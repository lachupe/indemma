---
id: "FEAT.748"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"visual": "Wall, doorway, posts and gable of 101335, 8050, 105252, 1685 and 114396 read as one stone without a slot, in the branch's pictures and again after the bake", "measurement": "Every new part closed, one mesh, within its limit; doorway and leaf measures equal the elven ones (test_rivendell_parts)"}
topic_plan: "self"
fast_check: "tests/test_rivendell_parts.py, tests/wall_kits_smoke.gd, tests/structure_dial_smoke.gd"
deep_check: "tests/town_sides_smoke.gd, tests/elven_lids_map_smoke.gd, tests/side_draw_smoke.gd"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "handed-over"
branch: "feat/rivendell-one-look-1224@313fc5a42f"
worktree: "mume3d-rivendell-look"
stage_note: "merged with main 75eaca60e2; rented tests 8 of 8, python 166 ok; gate not run (no Godot here); lands with or just before the next bake"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-rivendell-look", "branch": "feat/rivendell-one-look-1224@313fc5a42f", "started": "2026-12-25T00:09:09Z"}
---

# FEAT.748 — Rivendell's houses wear one look: doorways, corners, leaves, pillars and pavilion roofs match the new walls and slates
## Goal and scope

Request: the user, 2026-12-24, on three Rivendell pictures: "So, i like the idea, but the mixture of different models makes it look inconsistent"
(whole words under "Request and findings").
Outcome: the roofed houses of Rivendell and of the Grey Havens wear one family of parts each: bays, doorway, leaves, corner post, pillars and
gable in one stone and one tone, and the roofs no plan covers in the colour of the planned slates. The gable's foot reaches down to the wall
where a corner post is taller than the wall.
Not included: walls and doorways between open rooms (yards, platforms), garden walls, low walls, fences, pavilion roofs in dark wood, the wide
doorway, 115387 Jaagern's Foundry. They keep their old models (bake rule 5.14 and the rooms' own words).
Depends on: feat/rivendell-homes-1444-1223 (planned roofs of the homes).
Constraints: ADR 0530 (elven roof shapes), bake rule 5.14 (place kits are for roofed rooms). White plaster of other peoples stays as it is.

Fact and owner: the pieces of each kit, `data/props/wall_kits.json` read by `src/shared/map/wall_kits.gd`

## Acceptance

- A roofed house of Rivendell or the Havens draws no piece of the old `elven` kit but the wide doorway: kits `rivendell_house`,
  `rivendell_panel` and `havens_house` name files of their own family only (tests/test_rivendell_parts.py, DoorsAndPosts). Seen in the
  rooms after a bake that lays them.
- Bays, doorway and posts of a front have one tone in every shade (tests/wall_kits_smoke.gd, check_even_fronts); the wide doorway the
  rough elven kits share keeps their shades. Mean colour of wall pieces beside each other within 1 of 255 (visual, after the bake).
- The gable has the wall's mean colour in sun and shade (within 3 of 255) and is no blotchier than the wall: its material is as even as
  the wall's (tests/structure_dial_smoke.gd, gable plaster); other peoples' plaster keeps its blotches.
- No slot between wall top and gable, also while the recorded post tops are still 4.4 (before the bake of the new posts), in every roof
  size and in a room narrower than the gable's head is deep: the bearing under a post is the wall's own top (tests/structure_dial_smoke.gd,
  gable_foot_rule; tests/side_draw_smoke.gd, own_wall_top).
- Doorways and leaves open as wide and high as the elven ones did: opening and leaf measures equal (test_rivendell_parts), a doorway of
  an even kit 4.4 wide and 4.15 high, of the others 4.4 by 4.4 (tests/wall_kits_smoke.gd, check_lookup).
- Every new part is one mesh with its picture and relief, closed, within its triangle limit; only `panel` (420) and `panel-window` (430)
  stand above 400, by the user's word of 2026-12-24; no other check is looser than on main.
- Other peoples' plaster, shades and roofs are unchanged (tests/wall_kits_parity_smoke.gd, tests/town_sides_smoke.gd).

## Validation

Fast: `tests/test_rivendell_parts.py`, `tests/test_family_parts.py`, `tests/test_model_stand_ins.py`, `wall_kits_smoke`, `wall_kits_parity_smoke`,
`structure_dial_smoke`.
Deep: `side_draw_smoke`, `elven_roof_smoke`, `town_sides_smoke`, `elven_lids_map_smoke`, `architecture_smoke`, `scripts_compile_smoke`.
Visual: Rivendell from above, 101335 and 8050 from the north, 105252; the Havens 1685 from the north and 114396, from the branch; after the
bake the same views and one house of each place without swapped files.
Capture rooms: 101335, 8050, 105252, 1685, 114396

## Decisions and evidence

The old grey doorways, leaves and posts stand between the new walls from the landing until the bake that lays the new ones; land close to it.
The wide doorway is shared with the rough elven kits and keeps their shades.

## Handoff / resume

Updated: 2026-12-24 (CET)
Commit: the tip of feat/rivendell-one-look-1224
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: new parts, even tone, gable plaster, wall head; merged with main of 75eaca60e2 (generated tables rebuilt); only the bake is left
Validation: on the pushed tip 313fc5a42f the rented run of wall_kits, wall_kits_parity, elven_roof, structure_dial, side_draw, town_sides, architecture and scripts_compile smokes passed 8 of 8, and 166 Python tests passed; gate and bake not run
Next action: landing, then the bake
Blockers / unverified: the rooms as a real bake lays them

## Request and findings 2026-12-24

The user on three Rivendell pictures: "There are old broken roofs seen in the background. The walls are mixed from new and old models. And the old ones are smeary, not sure why. They are either very low poly, or the images were bad." and "So, i like the idea, but the mixture of different models makes it look inconsistent". Measured: the pictures show the world of the last bake with the old wall model (elven_house/wall: 62 percent of its front leans 1 to 20 degrees, big uneven triangles) and the old roof models; the new bays and repaired pavilion roofs are in feat/house-kit-all-1223 and come with the next bake. Still old in kit rivendell_house after it: corner, gate-open, door-leaf, the pillar parts; and the pavilion roofs' beige tile beside the new silver-grey slates.

## The user's answer, 24 December: panel limits

Asked whether the two Rivendell wall panels may have 420 (plain) and 430 (with window) triangles instead of 400 (FEAT.407): > Sure The rise holds for these two panels only; every other part keeps its limit.

## Panel limits raised with the user's word

The user allowed 420 triangles for panel and 430 for panel-window (Rivendell, the tucked ends), these two only, answering 'Sure' on 2026-12-24 as relayed by the coordinator; every other part keeps its limit. tests/test_rivendell_parts.py names the two (RAISED_BY_THE_USER).

## Note 2026-12-25

Tip of feat/rivendell-one-look-1224 is 1484d40829 (supersedes b29c93e723); rented tests 11 of 11 passed there: structure_dial, elven_roof, wall_kits, side_draw, town_sides, architecture, scripts_compile, kit_stair, ceilings, house_parts, far_ways
