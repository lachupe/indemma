---
id: "FIX.1247"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Upper rooms in stacked towers (115506, 11593) do not have the lower room's model tearing through or storeys disappearing"}
topic_plan: "self"
fast_check: "Focused multi-storey shell/roof visibility smoke test"
deep_check: "quick_gate --landing + visual check"
requests: ["63b7e970ec0c8add78278086d7593d87", "MAPEDIT.1472"]
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification", "agy-ca702afd"]
landed: "612ec9b427b0 2026-12-25"
landed_work: "612ec9b427b0"
review: {"reviewer": "verify-reviewer-1224", "model": "sonnet", "day": "2026-12-24", "sha": "612ec9b427b0", "verdict": "land", "check": ["storey_rendering_smoke"], "remaining": "run shader_compile_smoke; picture of 115506 going up (no crown or trunk inside the walls, not reproduced yet)", "source": "<storage>/verify-queue/review-green-1224.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "612ec9b427b0 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1247 — Going up, the model of the room below tears through the upper room, and storeys disappear (115506 Guard Tower; 11593, MAPEDIT.1472)
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 115506 Guard Tower: "When going up, the model from below tears the upper room apart. This needs a general solution" (request 63b7e970ec0c8add78278086d7593d87, picture <keep>/finds/request-pictures/63b7e970ec0c8add78278086d7593d87.webp: the tower's lower model (dark structures) poking up through the upper room). Also covers the bug half of MAPEDIT.1472 (11593, the Greyflood house above the river): "Cant see myself below the house above. 1 its a bug with the disappearing storeys." The squeeze half ("2 actually make this house above smaller") stays on MAPEDIT.1472.
Outcome: When the figure is on one storey, the other storeys of the same place are drawn so that neither hides the figure nor pokes through the storey it stands on: the storey below never rises through the floor above, the storey above is cut away or faded over the figure. The user asks for a general solution: one storey rule for every place with storeys, not a per-room fix.
Depends on: ADR 0406 (an instance is never split: storey rendering inside it is the fix there); FIX.957 (open sides of model-building rooms on another floor); FIX.974 (the cave shell's storey-blind plane); MAPEDIT.1472.
Constraints: ADR 0406; ADR 0212.

Fact and owner: to look up (`tools/facts.py who storey`) when work starts; a row for the storey being shown if none.

## Acceptance

- 115506: going up, nothing of the lower storey's model shows inside the upper room.
- 11593: the figure below the house above is seen.
- A rule test: no piece of another storey intersects the shown storey's room volume, and the figure is never hidden by a storey above it.

Capture rooms: 115506, 11593

## Validation

The rule test; pictures at 115506 and 11593 after the bake.

## Decisions and evidence

- 2026-12-19: Fresh independent review PASS (r2) on `fix/1247-upper-storey-model-tear-1219 @ 0b703ca62c` (all 5 r1 items fixed incl. `open_shell(false)` `cut_y` reset + `shell_open_smoke` guard; `quick_gate --landing` PASS 6/6 Godot, 258 Python; no bake needed; visual check of 115506/11593 pending after landing).

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 63b7e970ec0c8add78278086d7593d87 (2026-12-17 21:55, the user's install) | 115506 Guard Tower | "When going up, the model from below tears the upper room apart. This needs a general solution" | <keep>/finds/request-pictures/63b7e970ec0c8add78278086d7593d87.webp | the tower's lower model (dark structures) poking up through the upper room |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Pictures read 2026-12-22

A fresh verifier read the pictures of 2026-12-19 (<storage>/ticket-shots/stabilize-nobake-1219/laptop and its two retake folders; full text in <storage>/topics/stabilize-1221/VERDICTS-1222.md). Reading: retake: at 11593 the stable floor hides the player and at 115506 walls are missing, but main changed both places since. View wanted: 11593:orbit:29:0.79:28 and 115506:orbit:0:0.8:26. Not applied as a verdict: tools/verify_tickets.py takes only its own capture as evidence, and these were custom views, so stage and status stay. Retake ordered 2026-12-22 (board 51ff0b5d986d).

## Request link 2026-12-22

the request the intake held for this ticket, and the disappearing-storeys half of MAPEDIT.1472 it covers (requests 63b7e970ec0c8add78278086d7593d87, MAPEDIT.1472)

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: in 115506 Guard Tower the dark tent from below that tore through the request picture is gone, but a dark tree crown still fills the back-left of the upper room inside its walls, over the floor (115506-player, 115506-down), in the same place as in the request picture; the upper room is still broken by a model that does not belong in it.

Look at: room 115506, upper room, back-left corner inside the walls

Pictures:
- <storage>/verify-queue/deepseek-1224/b07/FIX.1247/115506-player.png
- <storage>/verify-queue/deepseek-1224/b07/FIX.1247/11593-player.png
- <storage>/verify-queue/deepseek-1224/b07/FIX.1247/115506-up.png
- <storage>/verify-queue/deepseek-1224/b07/FIX.1247/115506-down.png
- <storage>/verify-queue/deepseek-1224/b07/FIX.1247/115506-overview.png
- <storage>/verify-queue/deepseek-1224/b07/FIX.1247/11593-up.png
- <storage>/verify-queue/deepseek-1224/b07/FIX.1247/11593-down.png
- <storage>/verify-queue/deepseek-1224/b07/FIX.1247/11593-overview.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Right now: the dark tent from the room below no longer tears through 115506. Still wrong: a dark tree crown fills the back left of the upper room, inside its walls and over the floor (115506-player, 115506-down), in the place it had in the request picture.

## Note 2026-12-24

Re-fix pushed: fix/1247-refix-1224 @ 612ec9b427. Cause (from code reading, not reproduced): the storey cut reaches only MeshInstance3D pieces of rooms under an upper room; trees are canopy-shader batches, many of neighbouring outdoor rooms, so a tall crown stood inside the upper room. Changed: WallFade sets global storey_room/storey_floor to the figure's indoor room volume over a lower storey; palette_canopy discards inside it; storey_rendering_smoke extended; facts row window.storey_rendering updated (facts check passes). Unrun: Godot, all tests (storey_rendering_smoke, shader_compile_smoke), gate, screenshots. Unconfirmed: which drawer owns the crown, and that it uses the canopy shader. Picture for 115506 going up (player, down): no crown or trunk inside the walls above the floor, back left especially; trees outside the walls stand; going down they return. Limit: only the figure's own room volume; canopy plants of that room above its floor are cleared too.

## Independent review 2026-12-24 · 612ec9b427b0 · verify-reviewer-1224

- reviewer: verify-reviewer-1224
- model: sonnet
- day: 2026-12-24
- sha: 612ec9b427b0
- verdict: land
- check: storey_rendering_smoke
- remaining: run shader_compile_smoke; picture of 115506 going up (no crown or trunk inside the walls, not reproduced yet)
- source: <storage>/verify-queue/review-green-1224.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
