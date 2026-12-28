---
id: "FIX.1275"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Floor of Barazinbar (72) renders cleanly without dark circular layered mesh artifact"}
topic_plan: "self"
fast_check: "Focused room/prop/shadow geometry rule test"
deep_check: "quick_gate.sh + bake + visual check"
requests: ["5290c84fccdbee1ba825f06c63362e02"]
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bake", "Tickets Verification", "agy-ca702afd", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "74f375af77ae 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1275 — Dark circular translucent mesh artifact on the ground in Barazinbar (72)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Floor of Barazinbar (72) renders cleanly without the dark circular layered translucent mesh artifact.

Capture rooms: 72

## Validation

- Focused room/prop/shadow geometry rule test
- `tools/quick_gate.sh --landing`

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Player request
- Request `5290c84fccdbee1ba825f06c63362e02` (2026-12-18T22:47:04.812Z, install `10947ad3`), rooms: Barazinbar (72)
  > whats this on the ground?

## Request picture

- `<keep>/finds/request-pictures/5290c84fccdbee1ba825f06c63362e02.webp` (Barazinbar (72))

## Pictures read 2026-12-22

A fresh verifier read the pictures of 2026-12-19 (<storage>/ticket-shots/stabilize-nobake-1219/laptop and its two retake folders; full text in <storage>/topics/stabilize-1221/VERDICTS-1222.md). Reading: fail: no: the big dark polygons in the middle are gone, but a brown see-through ring still arcs over the floor and the stair, with torn dark shards left, right and at the bottom (fix1275_72_barazinbar). View wanted: room 72, the whole floor from above. Not applied as a verdict: tools/verify_tickets.py takes only its own capture as evidence, and these were custom views, so stage and status stay.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 5290c84fccdbee1ba825f06c63362e02)

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED fix: 0995c4b496; check: tests/shell_open_smoke.gd (read only via commit) why: storage/ticket-shots/stabilize-nobake-1219/laptop/fix1275_72_barazinbar.png (taken 12-19 11:15, after the fix; I opened it) still shows a dark see-through ring arcing over the floor and stair of room 72, with torn dark shards left, right and bottom. No later commit names the fault. not checked: a fresh picture of today's main (window_roofs.gd changed on 12-20..12-22, so it could differ).

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the dark circular translucent mesh ring and torn dark shards are still visible over the stone floor of Barazinbar in 72-player.png, the same complaint as before

Look at: room 72, floor and stair in 72-player.png

Pictures:
- <storage>/verify-queue/deepseek-1224/b09/FIX.1275/72-player.png
- <storage>/verify-queue/deepseek-1224/b09/FIX.1275/72-overview.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Right now: the large dark disc in the middle of 72's floor is gone. Still wrong: a translucent arc and torn dark shards remain round the floor's rim (72-player).

## Note 2026-12-24

Re-fix on fix/1275-refix-1224 @ 13cc77e4f7 (pushed, not landed). Cause: the mountain model is double-skinned (rock skin plus a smooth inner cone facing the middle); opened and drawn cull_back, the far half of the cone was the arc and scattered ledges of the far rock the shards. Change: opened shells wear palette_shell.gdshader (both sides drawn, faces authored toward the shell box middle discarded); fade body shared in palette_fade.gdshaderinc. Unrun: all Godot tests incl. shell_open_smoke and shader_compile_smoke, gate, pictures, warm_kinds census; .uid files for palette_shell.gdshader and palette_fade.gdshaderinc not generated (needs a Godot import, gate will ask). Evidence so far is a software render of the GLBs only. A picture of 72 must show: no arc across floor or stair, no torn shards, one unbroken see-through rock ring at the mountain's edge. That ring stays by the user's 60% decision; removing it needs the user.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
