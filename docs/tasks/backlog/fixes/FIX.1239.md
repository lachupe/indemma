---
id: "FIX.1239"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Door leaves fit their own openings (sill, width, height) in 8567, 116313, 117114, 11995"}
topic_plan: "self"
fast_check: "Focused door-leaf/opening fit smoke test"
deep_check: "quick_gate --landing + visual check"
requests: ["500da91e07b5ff42e699e5d73165e07d", "d5423a592a21c2812b19ed30a8d07b7e", "6402bcaca501594f1a495b2b44a01bf8", "373abcb6758d3a9cb2a4f83206dcaab7"]
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bake", "Tickets Verification", "agy-ca702afd", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "74f375af77ae 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1239 — A door's leaf is not fitted to its own opening: a found rock door hangs above or stands small before its cave mouth, a plank gate towers over a low field wall (8567, 116313, 117114, 11995)
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 8567 Dried Out Lake: "the door is flying above the entrance. This rock, is quarry. Which is also too small for the entrance" (request 500da91e07b5ff42e699e5d73165e07d, picture <keep>/finds/request-pictures/500da91e07b5ff42e699e5d73165e07d.webp: a yellow quarried-rock door sitting on top of the cave mouth, above the opening and smaller than it); 116313 Dreadful Cave: "Same shit - too small door" (request d5423a592a21c2812b19ed30a8d07b7e, picture <keep>/finds/request-pictures/d5423a592a21c2812b19ed30a8d07b7e.webp: a small boulder door standing in front of a much larger rectangular opening); 117114 Edge of the Brush: "It used to be too huge, not its too small. The door." (request 6402bcaca501594f1a495b2b44a01bf8, picture <keep>/finds/request-pictures/6402bcaca501594f1a495b2b44a01bf8.webp: a small grey boulder in front of a big carved tunnel mouth); 11995 Trail past a Small Farmhouse: "The door does not fit. The procedural wall is also so-so" (request 373abcb6758d3a9cb2a4f83206dcaab7, picture <keep>/finds/request-pictures/373abcb6758d3a9cb2a4f83206dcaab7.webp: a tall arched plank door standing in a low drystone field wall, far taller than the wall).
Outcome: A door's leaf (found rock face, plank gate, any leaf) is sized and seated from the opening it closes: it stands in the opening, its foot on the opening's sill, its width and height those of the opening, in rooms of every kind. Root class: the leaf and its opening are measured by two different writers. FIX.1095 (landed 9ca51ad1bf) moved the found rock face from the West-gate size to `leaf.size`, and now it is too small and, at 8567, set on top of the mouth: the opening that the face covers is not the doorway the leaf reads. A plank gate keeps a house door's height in a low field wall (11995). The field wall's look ("so-so") is out of scope; note it on the drystone wall ticket when one exists.
Depends on: FIX.1095 (the face's size from its own doorway, landed, did not hold); MAPEDIT.1358 ("the door does not quite fit the opening"); FIX.1199 (a hidden door's cover cut from its face's wall); FIX.907 (a door in a wall never laid).
Constraints: ADR 0212 (one fact, one writer); ADR 0303 (a room's look says its door); ADR 0038/0427 (archways).

Fact and owner: to look up (`tools/facts.py who WayObject` / `way.leaf`) when work starts: the leaf's size and seat must come from the one writer of the opening.

## Acceptance

- 8567, 116313, 117114: the rock door fills its cave mouth: its bottom on the mouth's floor, its width and height the mouth's within a hand's width; nothing of it above the mouth.
- 11995: the gate in the field wall is no taller than the wall's opening.
- A rule test over the drawn ways: every leaf's box lies inside its opening's box and covers it (no leaf larger, smaller beyond a tolerance, or off its sill).

Capture rooms: 8567, 116313, 117114, 11995

## Validation

The rule test as a smoke over the release map; pictures of 8567, 116313, 117114 and 11995 after the bake.

## Decisions and evidence

- 2026-12-19: Fresh independent review PASS (r2) on `fix/1239-door-leaf-fit-opening-1219 @ 2b6254aee6` (all 3 root causes + `yard_face_gates` `per_face` fix; `quick_gate --landing` PASS 5/5 Godot, 410 Python; NEEDS BAKE + visual check of 8567/116313/117114/11995).

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 500da91e07b5ff42e699e5d73165e07d (2026-12-17 21:17, the user's install) | 8567 Dried Out Lake | "the door is flying above the entrance. This rock, is quarry. Which is also too small for the entrance" | <keep>/finds/request-pictures/500da91e07b5ff42e699e5d73165e07d.webp | a yellow quarried-rock door sitting on top of the cave mouth, above the opening and smaller than it |
| d5423a592a21c2812b19ed30a8d07b7e (2026-12-17 21:19, the user's install) | 116313 Dreadful Cave | "Same shit - too small door" | <keep>/finds/request-pictures/d5423a592a21c2812b19ed30a8d07b7e.webp | a small boulder door standing in front of a much larger rectangular opening |
| 6402bcaca501594f1a495b2b44a01bf8 (2026-12-17 21:20, the user's install) | 117114 Edge of the Brush | "It used to be too huge, not its too small. The door." | <keep>/finds/request-pictures/6402bcaca501594f1a495b2b44a01bf8.webp | a small grey boulder in front of a big carved tunnel mouth |
| 373abcb6758d3a9cb2a4f83206dcaab7 (2026-12-17 21:48, the user's install) | 11995 Trail past a Small Farmhouse | "The door does not fit. The procedural wall is also so-so" | <keep>/finds/request-pictures/373abcb6758d3a9cb2a4f83206dcaab7.webp | a tall arched plank door standing in a low drystone field wall, far taller than the wall |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned.

## Map-edit package 2026-12-21

For the verifier, two rooms:
- 116313 west (MAPEDIT.1361, already listed): "exit west has no wall around the door". Look for the wall round the leaf, not only for the leaf's size.
- 118096 (MAPEDIT.1382, please add): "doors are broken"

Capture lines: `dreadful-door:116313:side:west`, `log-yard-door:118096:orbit:0:0.6:8`

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 500da91e07b5ff42e699e5d73165e07d, d5423a592a21c2812b19ed30a8d07b7e, 6402bcaca501594f1a495b2b44a01bf8, 373abcb6758d3a9cb2a4f83206dcaab7)

## Verification 2026-12-24: failed (the user)

The user, 2026-12-24, on the off-screen picture 116313-side-west.png (main 8cbc59f499, <storage>/verify-queue/plan-1224): "This screen shows 1 failure and one possible failure: The rock is kinda small for a door, does not cover most of the opening. May be the opening is too big". The square shape of the opening is the separate ticket on natural cave openings.

## Note 2026-12-24

2026-12-24 (116313 west): branch fix/1239-refix-1224 @ 981153f783, pushed, not landed. Cause: the cave shell carves and sizes an arch for a rock door (2.8 wide x 4.99 tall at 116313 west), but the runtime asked for it only on leaf kind plug; the way row says boulder, so a 2.7x3.4 rounded boulder hung in it. Change: plug, boulder and heap leaves fill the shell's arch with its rubble fall (way_looks.gd); where the shell measured no hollow, the row's opening stands; rule added to tests/door_leaf_fit_smoke.gd. Reaches every boulder/heap side inside a cave shell (about 260). Unrun: Godot, tests, gate, picture. Not covered: kit and slab leaves in shell arches; boulder sides outside a shell (8567, 117114); the 6921 face of this door keeps its framed 2.7x3.4 boulder; 'no wall around the door' (MAPEDIT.1361) and MAPEDIT.1382; the square outline is FEAT.754. Picture must show at 116313 west: the rock fall covers the arch side to side and floor to top, no daylight past it, then open and the gap clear; also 116313 south and 100838 north.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
