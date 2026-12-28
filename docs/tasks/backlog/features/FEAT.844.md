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
landed: "4b01d1d581a6 2026-12-28"
landed_work: "77840afd3e21"
review: {"reviewer": "codex-fresh-ered-1228", "model": "Codex high", "day": "2026-12-28", "sha": "bcf6951be7ae", "verdict": "land", "check": ["dwarven_hall_smoke", "town_hillside_smoke", "ceilings_smoke", "ceiling_halls_smoke"], "source": "storage/ered1228/fresh-review.md, cleared for ramp application and verification. Six-room revision preserved the western home door, place_by_hand check clean and test_specs_apply.py passed. Whole-room visual acceptance after bake.", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "landed": "4b01d1d581a6 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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
