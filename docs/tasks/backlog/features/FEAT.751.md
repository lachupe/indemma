---
id: "FEAT.751"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"visual": "Caras Galadhon gate stands on the middle of its road, white bridge 21954 is drawn, platforms look out over the forest"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "89 Python tests round the change; mallorn_city_smoke.gd"
deep_check: "Trial pictures of halls, pavilion, forge and platforms 22022, 22009, 22041; bake and landing gate"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/lorien-city-1224"
worktree: "mume3d-lorien"
stage_note: "Assigned to House kit on the user's word (2026-12-24); in work"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-lorien", "branch": "feat/lorien-city-1224", "started": "2026-12-24T21:54:47Z"}
---

# FEAT.751 — Caras Galadhon in Lorien on the house kit: walls, gate, tree houses and halls
## Goal and scope

Request: The user, 2026-12-24, to House kit: "Start 2 parallel sessions on lorien city and vale city (near beorn) / Oh and one more session on the dol guldurs settlement!" Later points: see the notes; the coordinator (2026-12-24, board) added the gate and the bridge 21954.
Outcome: Caras Galadhon (rooms 21955 to 22047, 22522 to 22525, 119481) is built on the house kit: turf wall with fosse, gate, great mallorns, flets, halls; the city stands in the middle of the four A Deep Fosse rooms (21829, 21830, 21823, 21824), no other room moves.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The city's gate stands on the middle of the road that leads to it (the old model's gate stands about 8 m east of it).
- The white bridge 21954 before the gate is drawn (white stone deck, solid below), not the grey corner slab.
- From the platforms, wall walks and towers (22529, 22026, 22041) one sees the golden forest to the horizon, with the wall and fosse below and the Celebrant in the south; no leaf ring at eye level.
- The city and its tree houses, halls (Hall, Library, pavilion, forge) are drawn in the house kit's materials and no archway stands anywhere.

## Validation

Python: the 89 tests round the change at the tip, then the full run (test_plant_levels fixed at the tip); Godot smokes scripts_compile_smoke and mallorn_city_smoke.gd; trial pictures of the halls, pavilion and forge; gate before hand-over. Details: storage/topics/feat-633/review-43/claude-1221/lorien-1224.md.

Capture rooms: 21954, 22022, 22009, 22041

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request, 2026-12-24

The user, 2026-12-24, to House kit: "Start 2 parallel sessions on lorien city and vale city (near beorn) / Oh and one more session on the dol guldurs settlement!" Place: Caras Galadhon, rooms 21955 to 22047, 22522 to 22525, 119481. Branch feat/lorien-city-1224.

## The user on the platforms, 24 December 2026

On the pictures of the tree platforms: "This lorien platforn does not provide any view into the valleys." Platforms, wall walks and towers look out: no leaf ring at eye level, the golden forest to the horizon, the wall and fosse below, the Celebrant in the south (22529, 22026, 22041).

## The look and the city's place outside, 24 December 2026

The user on the sample pictures: "I think it fits well. We have an issue with lorien that there is like no place for the city cell and miniature." The look is approved. House kit's proposal, not yet decided: the city stands in the middle of the two by two block of the four rooms A Deep Fosse (21829, 21830, 21823, 21824), which become narrow strips round it.

## The city's place outside: decided, 24 December 2026

The user, asked whether the city should stand in the middle of the four rooms A Deep Fosse (21829, 21830, 21823, 21824) with these as narrow strips round it: "Go for it". The way in stays north of 21821 over the white bridge, 22495 gets narrower, no other room moves.

## Place on the map 2026-12-24

MAPEDIT.1526 (40dcaf480e on feat/lorien-city-1224): the city stands in the middle of its fosse, 24 x 20 m, the four Deep Fosse rooms as strips round it. Needs a found refresh and a bake.

## Note 2026-12-25

Caras Galadhon at feat/lorien-city-1224 @ bc85e492e4 (pushed, main merged). Checked: architecture_smoke, mallorn_city_smoke and the 14 other smokes of the branch green on the rented machine (run on 5c57e30595; after it only a private reach in mallorn_city_smoke was replaced by the public take(), architecture_smoke and mallorn_city_smoke rerun green on the tip); light Python 1036 passed, 1 red by design (test_bake_rules_page, rules numbered without a gap: this branch's rules are 5.18 and 5.19 while main has 5.14; green once 5.15 to 5.17 land). Done this round: mallorn_city.gd height (water level in the sheet's points) and three blocking loads (KitLoad.into); the far river takes the night dimming (far_river.gdshader); Hall 22021, Great Library 22020 and Pavilion 119481 carry sky roofed in data/overlays/readings.json (no rain, snow or open sky under their roofs); the ring road's stone is darker with a wider soft edge (city_turf.gdshader). Pictures (night deck dim, river dark, ring road, gate, bridge from above): storage/rented/results/feat-lorien-city-1224-1224-231629-3404653/. The bake must run and show: the new hand rows of 22020, 22021, 119481 (no house, roofed sky), grass for cobbles, hedges and stockades gone in the city, the green wall and fosse, the four Deep Fosse strips round the city (MAPEDIT.1526), the room trees as mallorns, fountain, Mirror basin, benches, forge roof; then a look at gate, lawn north and the night deck. NOT DONE: bridge 21954 with lorien_stone_bridge: the room is an L (ways south to 21821 and east to the gate 21955), BridgeModel.stands() takes a straight model only in a room that does not turn (turn 0), so the swap would draw nothing; it needs either the gate lane straight in line with the bridge (rooms 21955 and 21956 moved, a map edit) or a corner piece of the same stone; 21966 left alone. Not built yet: marble stair 21969, slit screens 22043-22045, tower 22046, flets at 13.8 m, stream in the fosse, lamps and chimes, glass panes look like tiles, dark crowns from below, 2.0 million triangles at lawn north.

## The user's word on bridge 21966, 2026-12-25

Asked in chat: "may the Graceful Bridge in Lórien (room 21966) become the white stone bridge? Its text says cut out of white stone, polished and inlaid with silver strands. I recommend yes." The user: "Sure". So 21966 gets lorien_stone_bridge in place of br1219_elven_ornate (ADR 0332). Only this room.

## Main and miniature, 26 Dec

Full-size Lórien city work including open sides at 1472ee94eb is on main. The separate miniature on feat/lorien-small-1225 @ bf0d4ffeb7 is with the coordinator for assembly. Kept open pending visual acceptance.
