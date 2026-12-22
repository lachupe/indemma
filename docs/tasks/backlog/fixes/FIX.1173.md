---
id: "FIX.1173"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Full entrance where space allows and compact fallback where constrained"}
topic_plan: "self"
fast_check: "Compare full and border-only mouth choices"
deep_check: "Walk both directions and check adjacent road clearance"
landed: "8cfaff737d44 2026-12-17"
visual_proof: {"landed": "8cfaff737d44 2026-12-17", "pictures": ["<keep>/finds/after-pictures/FIX.1173/e9813d687da2393ad8e06301ac2ac6a583e2adebdd2a8ce3cb817193d3749539-2026-12-19-2972-play-north.png", "<keep>/finds/after-pictures/FIX.1173/1117c71cd73f1a0a3316b9ba5186533c670351749c2abc0d5fea872fd7f5e7b8-2026-12-19-2972-play-south.png", "<keep>/finds/after-pictures/FIX.1173/c7d7a705a8cca08f362afe5b04c5f193364c9003b9b36d3ca8a5363f463dab77-2026-12-19-2972-overview.png", "<keep>/finds/after-pictures/FIX.1173/e97e46b6be4b58e29eb7330b66f9337584fb73c3a252038a4a6ed628ca5b26a8-2026-12-19-2972-close.png"], "scope": "bcacaea1c785ef6013e060306533f128f384868dc5b52eea144d04700dcd095b", "condition": "Full entrance where space allows and compact fallback where constrained", "head": "4f5aab19aeafeeb2743d05c18a6aaffc008c9e26", "reason": "yes: 2972-play-north and 2972-close show, north of the Stock Road, a full earth mound with a large arched dark cave mouth and a short apron down to the grass, no longer a small opening squeezed into the room's border; 2972-overview shows it standing clear of the road (the request picture itself was not readable here)."}
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "8cfaff737d", "verdict": "land", "check": ["test_mouth_relief.py", "test_side_pieces.py"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "8cfaff737d44 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1173 — Give single-room, single-entry caves a full entrance when space permits
## Goal and scope

User request f49c411ede1a272a6d98cf7705202a89, install 86c4c606, 2026-12-15, Stock Road 2972

> this cave to the north needs a better entrance. Please, fix cases where there is just ONE room, one cave, one entrace. It doesn't have to use the same small entrance we created for the cases when there is little space and it has to fit in the border region of the parent room.

The picture shows a small opening north of the road. Check available ground with wayin.drawn in bake/planes/mouth_choice.py drawn_table.

## Decision (the user, 2026-12-16; ADR 0401)

Asked which entrance cave mouths on flat land should get (the small rock comes from FIX.548's flat-land rule, not from little
space; 2972's cave is three rooms: Under an Archway 2976, The Serpents' Hole 123212, The Shaft 2977), the user answered: "In case
there is a whole room free for the cave and its entrance (I mean exit leads into a whole room which is an instance etc), I would
prefer a proper hill, mountain, cliff etc. With big or small, but proper entrance instance. On the flatland options might be
limited, then place the known icon. But possibly make it bigger, like 1.5-2 times bigger, so that it is obvious, this is the cave,
this is the entrance."

Scope from it: the rule is the cell beyond the side being free in the world (the cave in its own frame), not the number of the
cave's rooms. Today 2972:north is `drawn: knob`, `unlaid: raised alone on flat land` (data/world/mouth_seats.json).

## Acceptance

- A cave mouth whose cell beyond is free in the world (the cave in its own frame) is set into raised land, a hill, rock face or
  cliff, even where the land round it is flat. Verify 2972 north from the road and at the threshold.
- Where the cell beyond is taken and the land is flat, the small closed rock stays, drawn 1.5 to 2 times its former size.
- No boxy mound alone on a plain (FIX.548); adjacent paths stay clear.

## Validation

Compare roomy and constrained sites in mouth_rule_smoke and cave_mouths_smoke. Check grounding and both travel directions.

Capture rooms: 2972

## Implementation (2026-12-16, fix/1173-cave-entrances)

- bake/planes/mouth_land.py compute(): a raising way judged alone on flat land, or a hillside way on land too low for a bare opening
  (mouth_relief.hill_first()), is laid into the hill where the cell beyond is free (taken_beyond() False) and stays `unlaid` ALONE (the
  small rock) where another room holds it. The HILLS_ON_FLAT switch is gone; the hill path is the rule.
- knoll_lift() is an oval dome now: (1 - q^2)^2, its foot half the free cell and KNOLL_SPILL either side (knoll_across()), KNOLL_LONG
  as far behind, its crown just high enough (knoll_rise()) that the walls stand full height round the pocket; broad bumps, a crag and a
  wandering foot; no level top, no straight flank (the FEAT.305 knoll's "big trapezoid blocks"). About 18 units wide and 7.8 high on
  the tests' land; a neighbour's cell rises under 0.9 (150 seeds).
- src/runtime/rooms/cave_mouth.gd: KNOB_MOST and KNOB_ROCK 1.75 times. BankMouth's rock at the water reads KNOB_MOST too and grows
  alike: the same icon.
- Review (fresh Claude reviewer, 2026-12-16, after Codex's quota ran out): LAND; its three SHOULDs fixed here (the hill fitted to the
  free cell; the stand-area test moved to a room in the diagonal cell; the dome test now fails on the old knoll).
- The user's look for the hill's way in (old hill, sinking approach, dark oval, door leaf): FEAT.650.

## Request picture

<keep>/finds/request-pictures/FIX.1173.webp

## Handoff / resume

### Slice 2 (2026-12-17, branch `fix/1173-cave-entrances`, after bake1216k's step 7s red)

- bake1216k step 7s: KeyError 'enclosure' in side_pieces.candidates(). Reproduced on the kept inputs (prepare() alone, no bake):
  one key, `106065:east|`, an open side (`{"reason": "local_space"}`) under a hill mouth's footprint that covers only part of its line.
  The mouth hold's coursed branch put it in `trimmed`, which admits a key to candidates() as a course to lay past the mouth.
- Cause: the hold trimmed any side under a mouth, whether its record lays a course or not; the new, larger hill mouths reach this
  open side. Fix at the source: side_pieces.coursed() (a blocker, an enclosure or a body: what candidates() lays by) is the one test;
  only such a side enters `trimmed`. An open side under a mouth lays nothing, as an open side anywhere; a covered hold stays "mouth".
- Test: tests/test_side_pieces.py MouthTrim (any trimmed side is coursed and every key's candidates() reads its record; fails on the
  old branch). Notes: <storage>/topics/fix-1173/trimmed-notes.md.

## Verification 2026-12-19: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1173/e9813d687da2393ad8e06301ac2ac6a583e2adebdd2a8ce3cb817193d3749539-2026-12-19-2972-play-north.png
- <keep>/finds/after-pictures/FIX.1173/1117c71cd73f1a0a3316b9ba5186533c670351749c2abc0d5fea872fd7f5e7b8-2026-12-19-2972-play-south.png
- <keep>/finds/after-pictures/FIX.1173/c7d7a705a8cca08f362afe5b04c5f193364c9003b9b36d3ca8a5363f463dab77-2026-12-19-2972-overview.png
- <keep>/finds/after-pictures/FIX.1173/e97e46b6be4b58e29eb7330b66f9337584fb73c3a252038a4a6ed628ca5b26a8-2026-12-19-2972-close.png

## Independent review 2026-12-22 · 8cfaff737d · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: 8cfaff737d
- verdict: land
- check: test_mouth_relief.py, test_side_pieces.py
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
