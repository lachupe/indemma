---
id: "FEAT.748"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"visual": "After the bake wall, doorway, posts and gable of 101335 and 1695 read as one stone, without a slot"}
topic_plan: "self"
fast_check: "tests/test_rivendell_parts.py, tests/wall_kits_smoke.gd, tests/structure_dial_smoke.gd"
deep_check: "tests/town_sides_smoke.gd, tests/elven_lids_map_smoke.gd, tests/side_draw_smoke.gd"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/rivendell-one-look-1224"
worktree: "mume3d-rivendell-look"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-rivendell-look", "branch": "feat/rivendell-one-look-1224", "started": "2026-12-24T23:49:03Z"}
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
  `rivendell_panel` and `havens_house` name files of their own family only. Seen in the rooms after a bake that lays them.
- Bays, doorway and posts of a front have one tone; no hairlines at the joints. Mean colour of wall pieces beside each other within 1 of 255.
- The gable has the wall's mean colour in sun and shade (within 3 of 255) and is no blotchier than the wall.
- No slot between wall top and gable, also while the recorded post tops are still 4.4 (before the bake of the new posts), in every roof size.
- Doorways and leaves open as wide and high as the old ones did.
- Other peoples' plaster, shades and roofs are unchanged.

## Validation

Fast: `tests/test_rivendell_parts.py`, `tests/test_family_parts.py`, `tests/test_model_stand_ins.py`, `wall_kits_smoke`, `structure_dial_smoke`.
Deep: `side_draw_smoke`, `elven_roof_smoke`, `elven_lids_map_smoke`, `town_sides_smoke`, `house_roof_detail_smoke`.
Visual: 101335 (street, sun), 1695 (Havens) from the branch; after the bake the same views and one house of each place without swapped files.
Capture rooms: 101335, 1695

## Decisions and evidence

The old grey doorways, leaves and posts stand between the new walls from the landing until the bake that lays the new ones; land close to it.
The wide doorway is shared with the rough elven kits and keeps their shades.

## Handoff / resume

Updated: 2026-12-24 (CET)
Commit: the tip of feat/rivendell-one-look-1224
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: new parts, even tone, gable plaster, wall head; only the bake is left
Validation: smokes and Python tests on the rented machine; gate and bake not run
Next action: landing, then the bake
Blockers / unverified: the rooms as a real bake lays them

## Request and findings 2026-12-24

The user on three Rivendell pictures: "There are old broken roofs seen in the background. The walls are mixed from new and old models. And the old ones are smeary, not sure why. They are either very low poly, or the images were bad." and "So, i like the idea, but the mixture of different models makes it look inconsistent". Measured: the pictures show the world of the last bake with the old wall model (elven_house/wall: 62 percent of its front leans 1 to 20 degrees, big uneven triangles) and the old roof models; the new bays and repaired pavilion roofs are in feat/house-kit-all-1223 and come with the next bake. Still old in kit rivendell_house after it: corner, gate-open, door-leaf, the pillar parts; and the pavilion roofs' beige tile beside the new silver-grey slates.

## The user's answer, 24 December: panel limits

Asked whether the two Rivendell wall panels may have 420 (plain) and 430 (with window) triangles instead of 400 (FEAT.407): > Sure The rise holds for these two panels only; every other part keeps its limit.

## Panel limits raised with the user's word

The user allowed 420 triangles for panel and 430 for panel-window (Rivendell, the tucked ends), these two only, answering 'Sure' on 2026-12-24 as relayed by the coordinator; every other part keeps its limit. tests/test_rivendell_parts.py names the two (RAISED_BY_THE_USER).
