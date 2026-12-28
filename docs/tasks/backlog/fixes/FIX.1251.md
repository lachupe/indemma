---
id: "FIX.1251"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Cave junction shell at 60833 renders in one consistent rock material instead of five patched materials"}
topic_plan: "self"
fast_check: "Focused cave shell material consistency rule test"
deep_check: "quick_gate --landing + visual check"
requests: ["4598f21b3d050e13d40302ef7f9716a5"]
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification", "agy-ca702afd"]
landed: "b481c94467dd 2026-12-25"
landed_work: "eab1fa2129a8"
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "eab1fa2129a8", "verdict": "land", "check": ["tile_store_smoke"], "source": "storage/verify-queue/review-repaired-1225.md", "held_by": ["indemma-reviewer-1225"], "answers": "origin/main merged; branch const renamed CAVE_TOP_SHADER, no duplicate; fades() and cuts() keep SCAN_SHADER and the cave top; stone arrays have one owner (RockMass), CaveShellDraw.pictures() reads it", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "b481c94467dd 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1251 — A cave junction's shell is drawn in five different materials (60833 Junction in the Chasm Trail)
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 60833 Junction in the Chasm Trail: "Why is the cave structure here so different? Like 5 different materials?" (request 4598f21b3d050e13d40302ef7f9716a5, picture <keep>/finds/request-pictures/4598f21b3d050e13d40302ef7f9716a5.webp: the cave junction as a patchwork of differently textured shell pieces (rock, snow-white, blue, water), with DEATH and FALL marks).
Outcome: A cave's shell is one material family through its rooms, the changes only where the words change it, and a change blends. Root class: find who chooses each shell piece's material (per room, per side, from neighbouring land or water) and make it one resolver.
Depends on: FIX.793 (one course per closed stretch, one material resolver); FIX.974 (the shell's storey-blind plane); FIX.747 (the shell lays no floor its words state).
Constraints: ADR 0083; ADR 0212.

Fact and owner: to look up (`tools/facts.py who shell`) when work starts.

## Acceptance

- 60833: the junction's shell reads as one cave.
- A rule test: neighbouring shell rooms whose words name the same rock use one material.

Capture rooms: 60833

## Validation

The rule test; picture of 60833 after the bake.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 4598f21b3d050e13d40302ef7f9716a5 (2026-12-17 22:16, the user's install) | 60833 Junction in the Chasm Trail | "Why is the cave structure here so different? Like 5 different materials?" | <keep>/finds/request-pictures/4598f21b3d050e13d40302ef7f9716a5.webp | the cave junction as a patchwork of differently textured shell pieces (rock, snow-white, blue, water), with DEATH and FALL marks |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 4598f21b3d050e13d40302ef7f9716a5)

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 60833-player shows the junction's floor and near walls now in one grey rock, but the north side is still a patchwork: a tall speckled blue-black wall with a flat black sheet hanging over it beside the grey rock, and a bright white patch at the top right, the same pieces at the same places as in the request picture; they meet at hard seams, no blend

Look at: room 60833, north side behind the DEATH and DEATH-FALL marks (60833-player centre and top right)

Pictures:
- <storage>/verify-queue/deepseek-1224/b08/FIX.1251/60833-player.png
- <storage>/verify-queue/deepseek-1224/b08/FIX.1251/60833-overview.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Right now: floor and near walls are one grey rock. Still wrong: the north side of 60833 is the same patchwork as in the request picture: a speckled blue-black wall, a flat black sheet hanging over it and a bright white patch top right, hard seams.

## Note 2026-12-24

Rework 2026-12-24, branch fix/1251-refix-1224 @ 8f568dc854. Cause (read from code, not seen running): the north side of 60833 is the far side of chasm 60809; the curtain and cliff faces the runtime raises for shell rooms 60841/60842 were drawn in land rock beside granite shell. Change: MapRoomView.face_material gives a shell room the shell shader and stone; the bake writes rooms' surfaces into the cave_shell.bin header. NOT run: tests (incl. the new check in tests/tile_store_smoke.gd), gate, bake, screenshots. Needs a shell rebake for granite; until then those faces draw plain shell rock. To verify: 60833 looking north, the far side under 60841/60842 is the same grey granite as floor and near walls; the flat black sheet and the bright white patch were not identified and may remain. Not landed, not closed.

## Independent review 2026-12-25 · b481c94467 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: b481c94467
- verdict: hold
- check: tile_store_smoke
- source: storage/verify-queue/review-repaired-1225.md
- holders: indemma-reviewer-1225
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Independent review 2026-12-25 · 28359efba8 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 28359efba8
- verdict: hold
- check: tile_store_smoke
- source: storage/verify-queue/review-repaired-1225.md
- holders: indemma-reviewer-1225
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Independent review 2026-12-25 · eab1fa2129a8 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: eab1fa2129a8
- verdict: land
- check: tile_store_smoke
- source: storage/verify-queue/review-repaired-1225.md
- held_by: indemma-reviewer-1225
- answers: origin/main merged; branch const renamed CAVE_TOP_SHADER, no duplicate; fades() and cuts() keep SCAN_SHADER and the cave top; stone arrays have one owner (RockMass), CaveShellDraw.pictures() reads it
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
