---
id: "FIX.484"
kind: "fix"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "945cc9a8-eb81-5f35-9327-70f9596533ec"
stage: "in-progress"
branch: "fix/484-1225"
worktree: "mume3d-fix-484"
assignment: {"session": "945cc9a8-eb81-5f35-9327-70f9596533ec", "name": "945cc9a8-eb81-5f35-9327-70f9596533ec", "machine": "archalpha", "worktree": "mume3d-fix-484", "branch": "fix/484-1225", "started": "2026-12-25T09:57:43Z"}
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec"]
review: {"reviewer": "review-five-1225 sonnet reviewer", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "8cbf042017", "verdict": "land", "check": ["test_hut_culture_model.py"], "remaining": "bake; 12864 east waits on model building:dunland-round-house-ruined; west rough stone dwelling", "source": "storage/verify-queue/review-five-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
---

# FIX.484 — Instance culture mannish picks a town house for mud huts (12864) and the Dunlending encampment package (12856, 12855, 12836)

## Goal and scope

12864 Near an Encampment (south of the Sirannon), the user, frustrated. Words: primitive huts of branches and dry mud east, behind a large irregular wooden fence, small corral with a rickety gate; an unusual rough dew-covered stone building west. Drawn: a big half-timbered mannish town house + grey slab door.

Readings: space:a-decaying-hut (hut of branches packed with mud, culture "mannish", shown world_small): the culture "mannish" likely picks the town-house model. space:inside-a-small-stone-dwelling (shown portal): grey slab fallback. Fix: a hut-of-mud look for the east instance (Dunlending encampment huts drawn in the east room), a rough stone dwelling for the west; no slab.

One package with the Dunlending encampment mapedits (space:a-small-encampment, Dunland), all 16:09-16:10: MAPEDIT.572 (55e21a42, 12856 A Small Corral: make it an instance and move it and the rooms south of it 1 cell south), MAPEDIT.573 (34c0f3f6, 12855 A Small Encampment: no paved road, no stone walls, a Dunlending place), MAPEDIT.574 (152a2eed, 12836 Deep in the Mist: an entrance to the south is missing, at least a small cave).

## Acceptance

- 12864 east: mud/branch huts (no town house); west: rough stone dwelling; no slab door.
- Class count: instances whose reading says hut/mud/branch/primitive but drawn with a town-house model: before -> 0.
- The three mapedits done in the same package.

## Validation

Census of culture-picked models vs reading words, `tools/quick_gate.sh`; one off-screen look at 12864 when captures are requested.

Named checks: a new test: test_hut_culture_model.py (to be written by the fix: an instance whose reading says hut, mud or branch never draws a town-house model).

## Decisions and evidence

Related: FIX.483 (slab), FEAT.274 (S1: culture only after name/words/reading parts), FEAT.275, FEAT.276 (S5 icons), MAPEDIT.572, MAPEDIT.573, MAPEDIT.574. Source: HANDOVER-2026-11-13.

## Decision (2026-12-17)

Asked whether a ruined or decaying house of a people with its own house look should keep that look, the user answered:
"We likely need a decayed version of the hut then, dont we?". So a ruined house of a people takes that people's own ruined
look, and the Dunland one is requested as `building:dunland-round-house-ruined` (docs/model-requests.md, P3).
Until that model exists the way-in chooser keeps today's generic ruined house (Stabilization's call, so nothing regresses
meanwhile); the chooser change (one chooser instead of portal_look.py, door_models.py and door_look.gd, reading the
place's people) lands with the model.

Waits on model: building:dunland-round-house-ruined

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: read the hut/dwelling readings, make culture a fallback behind the reading parts, then process the three mapedits as one batch
Blockers / unverified: none; evidence is from the user's walk and not yet re-checked on main

## Update 2026-11-13 (batch 1113, branch mapedit/batch-1113)

Done by hand in tools/place_by_hand/hand_20261113_dunland_camp.json: A Decaying Hut 13226 (the hut of branches packed with dried mud beside 12864's camp) read culture "mannish", which drew the half-timbered town house; its materials now say culture dunlending, so Settlements.dunland_hut() draws the Dunlending hut (a one-room hand fix, no rule change). The camp's street 12855 and coop 12857 got the same culture (MAPEDIT.573). Still open: (1) the rule class (a Dunland hut whose reading names `mannish` or nobody is drawn as a town house; the census "instances whose reading says hut/mud/branch/primitive but drawn with a town-house model" is not run); (2) the west "unusual building of rough stone walls covered with dew" (space:inside-a-small-stone-dwelling, one room mume:5417134, front mume:8914264 south, drawn with a grey slab door) was not touched; (3) the encampment instance's own outside look from 12864 (space:a-small-encampment, icon hut): no Dunlending camp model exists, the question is whether Dunland_Round_House.glb / Tent_Dunland_Hide.glb should stand there. Status left open for these.

## Capture

Capture rooms: 12864, 12856
Look from the west at the huts east of 12864.
## Reopened, diagnosis (2026-12-17)

Old-bugs batch 7 closed this ticket on a census of town-house models; the review found the acceptance ("12864 east: mud/branch
huts") not shown: 13226 A Decaying Hut ("walls made of large branches packed with dried mud") is drawn as houses_ruined_cabin, a
ruined log cabin, and its seats row (data/world/mouth_seats.json buildings 12874:west) has culture "". The hand's culture
dunlending (tools/place_by_hand/hand_20261113_dunland_camp.json) reaches the people (data/world/people.json: 13226 dunland) but not
the drawing. Two causes:

1. The seats row's empty culture (fixed, branch fix/484-hut-culture-1217 @ e51bb5e6fe, quick_gate PASSED, architecture_smoke ok, handover_check ok, needs a bake): the land stage asked a front's people through a table
   keyed by the fronts_of() edge keys, while the look ways' extra fronts (bake/planes/entrance_fronts.py extra_fronts(), keyed
   "room:dir") carried no `into`; their people were the outside room's (12874: none) and their near size the default folk's. Now
   an extra front carries the room it leads into and every reader asks building_fronts.people_of_front() of the front; 81 of 258
   look ways change people on today's edges. Rule test in tests/test_entrance_fronts.py. Needs the land stage at the next bake.
2. The model (open, a rule decision): the way-in's look is chosen by bake/edges/portal_look.py entrance_model() (facts.json
   wayin.look; copies in bake/room_rules/side_records/door_models.py and tools/found_gd/edges/door_look.gd). It reads the
   region, never the place's people, and the ruin words come first: "A Decaying Hut" (icon hut) matches
   entrance_models.HOUSE_RUIN_WORDS ("decaying") and gets `ruined_house` (houses_ruined_cabin, houses_ruined_stone_cottage,
   houses_house_ruined) before house_look() could give `dunland_house` (next_dunland_round_house). door_models.hut_model() (the
   Dunland hut by culture) serves only buildings drawn in place, never a Portal's way in.

Next action: decide the order in entrance_model(): a house of a people with its own house look (the place's people from
people.json, facts.json place.people, instead of the region) takes that look even when ruined or decaying, and the ruined look stays
for peoples without one; fold the three entrance_model() copies into one while there (facts.json wayin.look owner). Visible change
(Dunland ruined huts become Dunland round houses): ask the user or Fable. Then check 12864 east on the whole room.
The rest of the 2026-11-13 scope holds: west stone dwelling 12853 is the user's MAPEDIT.944 (icon hut, no slab); the camp's huts
space:dunlending-hut (13228, 13229) stand Dunland_Round_House; MAPEDIT.572, 573 and 574 are done.

## Audit 2026-12-20

Stale stage `gate` cleared: people fix `e51bb5e6fe` landed 2026-12-17; model rule remainder stays open.

## Independent review 2026-12-25 · 8cbf042017 · review-five-1225 sonnet reviewer

- reviewer: review-five-1225 sonnet reviewer
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 8cbf042017
- verdict: land
- check: test_hut_culture_model.py
- remaining: bake; 12864 east waits on model building:dunland-round-house-ruined; west rough stone dwelling
- source: storage/verify-queue/review-five-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec
