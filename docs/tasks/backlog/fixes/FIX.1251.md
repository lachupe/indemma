---
id: "FIX.1251"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Cave junction shell at 60833 renders in one consistent rock material instead of five patched materials"}
topic_plan: "self"
fast_check: "Focused cave shell material consistency rule test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
landed: "30d5847bcc40 2026-12-19"
stage: "shots"
branch: "fix/1251-cave-junction-materials-1219@30d5847bcc40b18792d0ec754e560a34418e7b0e"
stage_note: "Verifier \u00b7 visual \u00b7 Cave junction shell at 60833 renders in one consistent rock material instead of five patched materials \u00b7 capture --queue"
requests: ["4598f21b3d050e13d40302ef7f9716a5"]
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
