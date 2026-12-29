---
id: "FEAT.844"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Hall of Rubies, Felak Mahal and west descent have height, supports and clear ways"}
topic_plan: "self"
fast_check: "dwarven_hall_smoke"
deep_check: "ceilings_smoke, ceiling_halls_smoke and post-bake hall and route views"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
landed: "03c9c11dd787 2026-12-29"
landed_work: "b128c3b0ee7d"
review: {"reviewer": "city_review_high", "model": "Codex", "day": "2026-12-29", "sha": "a759e3af39bc", "verdict": "land", "check": ["test_way_placement.py", "tower_passages_smoke", "way_mouth_smoke", "dwarven_hall_smoke", "ceilings_smoke", "ceiling_halls_smoke"], "remaining": "Release bake, placed wall census, route and stair clearance and views including crown and column bearings", "source": "Independent reviews storage/ered1228/city-independent.md and city-high.md through a759e3af39", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "landed": "03c9c11dd787 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FEAT.844 — Blue Mountains second pass on dwarven hall supports, cavern height, routes and furnishing
## Goal and scope

Request: User, 28 December 2026, Dwarven Kit. “Use images more. Take the results of the POC and apply them properly.” “Proper halls, proper columns, side columns etc.” “Then apply more and better placed props.” “S U E S W W N” returns to the original level west of the start. “So this should be some kind of ramp going down slowly to a lower level. Or stairs for the exit east.” “Images, descs suggest high, spacious caverns.” The kit is the base for Moria. Later steering, same night “I am off to sleep, make decisions yourself. Push this topic”.

Outcome: Apply the kit prototype in the Blue Mountains. Keep natural rock, art, doors and sightlines. Preserve the mines and Moria map. House Kit and TripoAI replies 1c660c23a6e4 and 304583600e1a.
Constraints: ADR 0087, 0186, 0190, 0456. Room masonry remains with room.masonry.

## Topic acceptance

- Full and half inner panels, stepped pillars and rib-bearing side supports share stonework. Keep exits and stair holes clear.
- Grand halls carry height and furnishings through connected rooms. Inspect the vast roof, darkness and carved figures of Mahal and the peaks of Gabil Felak. Preserve painted art and low occupied storeys.
- The westward descent from 97313 to the apartment hall reads in both directions. Preserve exits and storeys.

## Acceptance

- Compare room words and reference images against whole-room views. Inspect the Hall of Rubies, Felak Mahal and the descent. Check no columns stand across openings or reliefs.

## Validation

Capture rooms: 31, 25, 97313, 97325

dwarven_hall_smoke, ceilings_smoke, ceiling_halls_smoke and layout checks. Review and gate before handoff. Confirm views after shared bake.

## Handoff / resume

Working on feat/ered-luin-1228 from ed06893ce5 with room and route branches. Arch freeze during nb4-1228.

## Independent review 2026-12-28 · bcf6951be7ae · codex-fresh-ered-1228

- reviewer: codex-fresh-ered-1228
- model: Codex high
- day: 2026-12-28
- sha: bcf6951be7ae
- verdict: land
- check: dwarven_hall_smoke, town_hillside_smoke, ceilings_smoke, ceiling_halls_smoke
- source: storage/ered1228/fresh-review.md, cleared for ramp application and verification. Six-room revision preserved the western home door, place_by_hand check clean and test_specs_apply.py passed. Whole-room visual acceptance after bake.
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276

## Resume after 28 December 2026

Start with docs/plan/dwarven-kit-resume-1228.md on ledger (fc025740f81f). Check main and the actual package bake for fix/dwarf-ribs-1228 @45f4cf83b6 and feat/dwarf-memorial-1228 @6c5f6d8b35 before captures. First check the east opening at 97325 and grade west from 97313. Arch storage/ered1228/follow-up.views and dwarven-restart-1228.zip contain the camera list and comparison material. Keep Moria out.

## Moria coordination 28 December

User update superseding the hold on Moria — We already are starting up moria, claude session does. Alogn with it please and continue your work so far. Agreed with 8d4accec in da971fde608d. See docs/plan/dwarven-kit-resume-1228.md and storage/ered1228/fork-kit. Blue Mountains verification stays here.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

## Blue Mountains after nb10, 29 December

Main 00cbffb4b0 contains 45f4cf83b6 and 6c5f6d8b35. Arch bm-nb10-views-1229b 14/14 reviewed. See storage/ered1228/city-review.md, city-plan.png, nb10-landed.txt and Blue-Mountains-nb10.zip. 108 city footprints, no positive same-storey overlaps. 123 ramp height checks and reciprocal circuit passed. Columns now under ribs. City keeps eight coffins, four lamps, zero skeletons, forgotten tomb six. Visual acceptance stays open. East return still black above partial wall, tower 119449 translucent, neither stair view establishes spiral. User asked about narrow streets, legacy wall kit and solid stone. House Kit FIX.2246 census confirmed 199 old sides, 168 referencing dwarven, 167 possible runtime fitted substitutions. Dwarven session owns full replacements starting with Blue Mountains. Preserve market shop split MAPEDIT.182 and true cavern rock. Moria team owns activation and kept the level landing on their ramp.

## Deep overhaul after nb10

User, 29 December: “Please, give it abproper another overhaul. Deep one, removing the old kits, spacing the caverns properly, adding important pieces lost before.” Reopens implementation after nb10 camera review. Blue Mountains first, replace legacy sources, raise and separate natural spaces, restore inhabited upper bays and keep approaches clear. Preserve Moria team ownership and House Kit global selection.

## Independent review 2026-12-29 · 20504590e8a9 · stone_review

- reviewer: stone_review
- model: Codex
- day: 2026-12-29
- sha: 20504590e8a9
- verdict: land
- check: test_dwarven_halls.py, dwarven_hall_smoke, dwarven_galleries_smoke, ceiling_halls_smoke
- remaining: Gate, new bake and rendered wall census and whole-room views. Confirm the ramp shoulders, balconies, mountain interiors and stair sightlines.
- source: Independent reviews in storage/ered1228/stone-independent.md and vault-independent.md at 20504590e8
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276

## Independent review 2026-12-29 · 829135d35701 · stone_review

- reviewer: stone_review
- model: Codex
- day: 2026-12-29
- sha: 829135d35701
- verdict: land
- check: test_dwarven_halls.py, dwarven_hall_smoke, dwarven_galleries_smoke, ceiling_halls_smoke
- remaining: Release bake and placed mesh census, whole room camera checks. Confirm the ramp shoulders, balconies, mountain interiors and stair sightlines.
- source: Independent reviews in storage/ered1228/stone-independent.md and vault-independent.md including the ramp returns and gate fixes at 829135d357
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276

## Overhaul builds and views

Pushed feat/dwarf-overhaul-1229 @ 829135d357. Gate passed 9/9 with ceilings and stair included. Both reviews cover the tip. Handover passed, coordinator request bae704055b76. Local evidence storage/ered1228/overhaul-preview/Readme.md and Blue-Mountains-overhaul-preview.zip. Five views taken over nb10 confirm vaulted apartment galleries and filled ramp shoulders. Old lower walls still visible in this bake. After release run PYTHONPATH=. python3 ../storage/ered1228/installed-stone.py data/world and inspect old and OTHER rows, both ramp views, Mahal statue clearance and six tips, the pool, top tower rooms, lower tower shells, Rubies and stair. Compare storage/ered1228/installed-before.txt. Await the coordinator package, no trial bake.

## Package accepted

Coordinator accepted 829135d357 in the 13:00 set on 29 December, board f4a060398433, preserving both wall kit rows with FIX.2246. Release notification requested. Pre-bake proof on nb10 shows four tiers at 97328 and the dark hole filled from both ends of the grade. Three low legacy walls still visible in the preview are the three generic rest sections covered by this bake change.

## City follow-up

Continue on feat/dwarf-city-1229 off 829135d357. Grand staircase, paired tower shells, Felak Khazad and royal hall. Keep market widths per MAPEDIT.182.

## City clearance and release checks

Reviewed through 3f82c27f0d. At the 2 by 1 stair site the west half fits a 12 m diameter, turning counter-clockwise over 32 marble steps. Shared level spacing remains 4.6 m. Retain the old offsets between 44 and 18058 per MAPEDIT.181 and .798. North-side flights 3.24 by 9 m. Guild openings follow the three models' real bearings. Stone tree pendants, royal aisle and armour clearances measured in storage/ered1228/landmark-work.md. Verify after bake with storage/ered1228/city-baked.views and installed-stone.py.

## Independent review 2026-12-29 · a759e3af39bc · city_review_high

- reviewer: city_review_high
- model: Codex
- day: 2026-12-29
- sha: a759e3af39bc
- verdict: land
- check: test_way_placement.py, tower_passages_smoke, way_mouth_smoke, dwarven_hall_smoke, ceilings_smoke, ceiling_halls_smoke
- remaining: Release bake, placed wall census, route and stair clearance and views including crown and column bearings
- source: Independent reviews storage/ered1228/city-independent.md and city-high.md through a759e3af39
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
