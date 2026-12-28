---
id: "FIX.1757"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_auto_display.py: a settlement drawn as its model on a fitted footprint is centred on its way"}
topic_plan: "self"
fast_check: "python3 -m unittest tests/test_auto_display.py"
deep_check: "pictures of 14094 and 117802 from above after the bake"
implementers: ["02145e90-a40a-4b1b-9bf0-f117c511578b", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
landed: "a807a710be9a 2026-12-27"
review: {"reviewer": "fresh Opus subagent", "model": "opus", "day": "2026-12-26", "sha": "14946d5e7481", "verdict": "land", "check": ["test_auto_display.py"], "remaining": "after the bake: pictures of 14094, 117802 and 115027 east; found.json refreshed by the landing's found step", "source": "independent review 2026-12-26 of the follow-up on fix/bugfixing-laptop-1226d", "topic": {}, "recorded_by": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "landed": "a807a710be9a 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1757 — The village model at 14094 east stands on the room's corner, 8 units beside its road
## Goal and scope

Request: found by the review of FIX.1748 (Bugfixing session, 2026-12-26).
Outcome: the village stands with its entrance at the way that leads into it, and the road meets it there.

## Acceptance

- The way in at 14094 east lies at the baked opening and its road; the figure walks along the road into the village.
- 117802 east (a camp, 6.35 aside, the walk ends 8.6 before it) is looked at with it: cured, or its reason named.

## Validation

way_models_walk_smoke; a picture of 14094 and 117802 from above after the bake.

## Decisions and evidence

The model covers two cells, so the middle of its box is the room's corner. Do not bend the walk to the model instead (FIX.1748): the opening and the road are right.
Source: storage/topics/bugfixing-1224b/review-independent-1748.md.

## 117802 east

117802 east is not cured and need not be by this fix: its front is a hand placement, data/overlays/layout_hand.json facing 0.0, while the other east town and village fronts face 270. Turning it to 270 is the user's call (MAPEDIT.719); not done here. The proof of this fix is tests/test_auto_display.py test_a_settlement_drawn_as_its_model_on_a_fitted_footprint_is_centred_on_its_way, not way_models_walk_smoke, which passes with the bug. Acceptance at 14094 is visible only after a bake (3l, 6e, 6w, 8, 8s). Another village front stays 8.00 off: Lorien 21821 north, a hand placement (FIX.1783).

## Independent review 2026-12-26 · 4b7821a74a · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: opus
- day: 2026-12-26
- sha: 4b7821a74a
- verdict: land
- check: test_auto_display.py
- remaining: visible only after a bake (3l, 6e, 6w, 8, 8s): pictures of 14094 and 117802; 117802 facing 270 is the user's call; the GDScript copy of this step in tools/found_gd/layout/layout_placement.gd keeps the old rule; Lorien 21821 north is a hand placement (FIX.1783)
- source: independent review 2026-12-26, run fix-1757-village-on-road-1226-1226-103752-1429831
- recorded_by: 02145e90-a40a-4b1b-9bf0-f117c511578b

## Note 2026-12-26

Decided by the user, 2026-12-26: "Yes, turn it": the camp in the rolling hills (117802, hand portal mume:14342778 east) turns from facing 0 to face the path that leads to it (270); place and size stay. Built on a branch of its own after 4b7821a74a, same bake.

## 117802 east, correction

The section '117802 east' above, the 2026-12-26 reason and the review's remaining line are wrong: the camp does not stand side on. Tent_Camp_Eregion has its one gap on the model's side (tests/test_camp_way.py GAP_OFF_FRONT 270), so facing 0.0 turns the gap west, towards 117802, as commit e8ef0bcbc4 set it on 2026-12-24. The user was asked whether to turn it on that wrong premise and said 'Yes, turn it'; turning to 270 would put the gap south, so it is not turned (fix/1757-camp-turn-1226 holds the undo and the widened test). 117802's 6.35 aside is not explained by the facing and stays open.

## Note 2026-12-26

Lead session, 2026-12-26: checked against e8ef0bcbc4 and tests/test_camp_way.py: at facing 0 the camp gap already faces 117802, so the camp is NOT turned. The question to the user rested on a wrong reading; the user is told so. Still open: why the walk ends 6.35 aside and 8.6 before the camp.

## 117802 east, the reason

117802's reason, from the walk smoke of 2026-12-26 (run fix-1757-1792-fronts-1226-1226-103752-1429816: drawn=-6.35 walk=0.00 face=16.00 end=7.40) and the model's own outline: the game takes the middle of a model's FRONT face for its door (PortalIcon.front_door). Tent_Camp_Eregion's one opening is in the middle of its side (+X in the file, about 2 units wide as drawn), which facing 0 turns west. Drawn 16 across, 12.7 deep, its front face is 6.35 north of the way's middle: that is the '6.35 aside'. The '8.6 before' is that face's depth 16 less the walk's end 7.4. The gap itself is at the way's middle (0 aside) on the room's side line, 8, and the walk ends 0.6 short of it: path and gap meet, nothing to move. What is wrong is only where the game thinks this model's door is; the cure, if wanted, is the model's opening side recorded once (data/model_doors.json) and front_door answering it. Not changed.

## Independent review 2026-12-26 · 36a5b42962 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: opus
- day: 2026-12-26
- sha: 36a5b42962
- verdict: land
- check: test_auto_display.py, auto_display_smoke
- remaining: visible only after a bake (3l, 6e, 6w, 8, 8s): pictures of 14094 and 117802; Lorien 21821 north is a hand placement (FIX.1783)
- source: independent review 2026-12-26; 117802's reason is on the ticket (it is not turned)
- recorded_by: 02145e90-a40a-4b1b-9bf0-f117c511578b

## Note 2026-12-26

Follow-up 14946d5e74 on fix/bugfixing-laptop-1226d: the centring ran only for automatic displays, so Beorn's farmstead (hand says only "instance", no place) stood 8 aside; now one rule for both. Independent Opus review 26 Dec: land. Two of 1416 spaces change: beorns-farmstead (model 2x1 cells to 1x1, at its gate) and elven-village-2 (front 1597 north, look none, nothing drawn). data/overlays/found.json:2410 holds the old footprint; the found step of land_package.sh refreshes it. After the bake also a picture of 115027 east.

## Independent review 2026-12-26 · 14946d5e7481 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: opus
- day: 2026-12-26
- sha: 14946d5e7481
- verdict: land
- check: test_auto_display.py
- remaining: after the bake: pictures of 14094, 117802 and 115027 east; found.json refreshed by the landing's found step
- source: independent review 2026-12-26 of the follow-up on fix/bugfixing-laptop-1226d
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## Seen after nb2 (2026-12-27)

Pictures of main afe17b05de in <storage>/bugfix-1226/landed-nb2, looked at by Bugfixing laptop. From above: 14094's village has its gate on the way, 117802's camp opens to the west onto its room, 115027 E looks between the two houses. Good.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
