---
id: "FIX.2462"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "f73d77eed58d", "verdict": "land", "source": "<storage>/reviews-1230/review-2462-storeys-above.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
verification: {"scenario": "In first person under stair 105221 looking up, the rooms above stand with their roofs; storeys_above_smoke and storeys_above_map_smoke pass"}
topic_plan: "self"
fast_check: "tests/storeys_above_smoke.gd"
deep_check: "tests/storeys_above_map_smoke.gd"
---

# FIX.2462 — In first person every solid storey above is drawn, in miniatures and in towns
## Goal and scope

Request: the user, 2026-12-31, with a picture of the stair up from 105221: "The stair goes up in the air, and there is nothing to see. I can understand this in third person and high view, but fps should render all solid storeys above"
Outcome: in first person every storey above the body stands, with a roof on each part no storey stands on. Rooms under rock stay out; a body in a cellar or a cave sees what it saw. The other views stay as they are.
Depends on: FIX.2457
Constraints: replaces the raised deck rule of FIX.2457

Fact and owner: `window.storeys_above`, `src/shared/map/storey_read.gd` (`StoreyRead.Sight`)

## Acceptance

- In first person under stair 105221, looking up, the rooms above stand.
- A lower part of a house with no storey on it has its roof.
- Third person and the high view draw what they drew before.
- Frame time in first person at Weathertop, Lorien and Dol Guldur is measured before landing.

## Validation

`storeys_above_smoke` and `storeys_above_map_smoke`, then the smokes of buildings, lids and small places; pictures under 105221.

## Decisions and evidence

Rule and readers: `docs/current/map-layout.md`, "Storeys drawn". No Godot test has run yet; review first.

## Handoff / resume

Updated: 2026-12-31
Commit: f73d77eed58d6aa0a9d09290a4346bf67abe08a9 on fix/2462-storeys-above-1231
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: written
Validation: gdlint and facts clean; no Godot test, parse or picture yet
Next action: review by Reviews, then Godot tests and pictures
Blockers / unverified: everything Godot runs; frame time

## User's words and plan

The user, 2026-12-31, to Hause Kit Worker, with a picture of the stair 105221 up ending in the air (storage/topics/raised-decks-2457/user-1231-stair-into-nothing.webp): "I don't like this sight btw. The stair goes up in the air, and there is nothing to see. I can understand this in third person and high view, but fps should render all solid storeys above". This is wider than FIX.2457, which draws only an open deck over the room it spans, and it lifts the lead's limit 'no extra interior' for first person. Measured on the baked layout: (A) 57 miniatures have 87 rooms on storeys over the entrance's, cut away by StoreyRead.shown_storeys. (B) Instances with several storeys draw nothing over the body's storey in MapWindow.levels_drawn, except hillside towns (Rivendell, Blue Mountains) and pits (below: shown, Dunland), which already draw everything above in first person. Affected: Lorien, Fornost, Weathertop, Ost-in-Edhil, Tharbad, Dol Guldur, Grey Havens, castles, towers, houses. List: storage/topics/raised-decks-2457/storeys-above.json (the caves among them are not sorted out yet). Plan: in ViewRegime.EYES (1) shown_storeys has no upper bound from the entrance's storey up; (2) hillside_above becomes the rule for every instance: up to the frame's highest storey; roofs, walls and far view already follow hillside_top and house_top; (3) rooms underground stay out, rock closes over them; (4) an undiscovered room stays hidden; (5) MAP and THIRD unchanged; (6) StoreyRead.raised_deck then goes, the wider rule covers it. To check: miniature roofs and side pieces above the body, ceilings seen from below, room limit and frame time in Weathertop, Lorien and Dol Guldur. Client only, no bake.

## Written, waits for review

fix/2462-storeys-above-1231 @ f73d77eed5 on fix/2457-raised-decks-1231 (it replaces that branch's raised deck rule). Client only. gdlint and facts clean; no Godot test, parse or picture yet: Reviews was asked first (message 9d364eb0e8e2).

## Independent review 2026-12-31 · f73d77eed58d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: f73d77eed58d
- verdict: land
- source: <storage>/reviews-1230/review-2462-storeys-above.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## First Godot run

fix/2462-storeys-above-1231 @ a92d457ea1. Reviews: proceed to Godot (<storage>/reviews-1230/review-2462-storeys-above.md); two of its three notes fixed, the third (a cave body on a stated hillside) is as it was before. Green: storeys_above_smoke 41, storeys_above_map_smoke 1525 (222 places of several storeys, at most 95 rooms chosen at once of 289), unknown_house, town_hillside, village_lids, lids_ahead, storeys_below, bank_storey, local_spaces_synthetic, side_draw, elven_lids_map, hall_eyes, variance, scripts_compile. Red and the same without the change (ac89243703): local_spaces_smoke, two checks of reach_preload_smoke. Dol Guldur is all under rock and unchanged. Waiting for the running package: pictures (14 views) and first person frame time at Weathertop 5123 and Lorien 22001 against the base.

## Handover 2026-12-31

fix/2462-storeys-above-1231 @ a92d457ea1, reviewed. Open: the 13 pictures and the frame time (they wait for a free machine), then the gate and landing. Handover in <storage>/topics/raised-decks-2457/HANDOVER-1231.md.
