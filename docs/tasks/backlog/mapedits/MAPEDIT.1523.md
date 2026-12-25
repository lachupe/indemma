---
id: "MAPEDIT.1523"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "After the bake 120219 shows the new round tower and low guardhouse, not the old model"}
topic_plan: "self"
fast_check: "tests/test_gate_tower.py"
deep_check: "tests/space_shell_smoke.gd"
landed: "dcacea7d345f 2026-12-24"
landed_work: "dcacea7d345f"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "House kit", "Mapedit workers session"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["test_gate_tower.py", "space_shell_smoke"], "remaining": "height in the game", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "dcacea7d345f 2026-12-24", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 dcacea7d345f e1d8d5321ff2bccc the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1523 — Bree's east gate: the old tower model goes, a tower that fits the kit stands there

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance
- 120219 shows a round stone tower with an open railed top and one low guardhouse; the old model Bree_East_Gate_Tower.glb is drawn nowhere
- The seven rooms inside (117641 to 117647) and their ways stay as they were, and the tower leaves the gate room free below the eaves

## Validation

Use the reported camera for its room when available. Specify the relevant side and a view of the entire room.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Fact and owner: <the hand row this edit writes and the tool that owns it, e.g. room.hand_position: tools/place_by_hand.py>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## The user's look

The user, 2026-12-23, on the rendered picture bree-east-tower.png: "1 looks good!" (question: take the new tower as it is, judge the height in the game). Branch feat/bree-east-tower-1223.

## Request and acceptance

Request (the user, 2026-12-23): "this tower at the east gate, it has to go. I mean the old model we are using does not fit the city anymore. Can you check and replace it?" Rooms 117641 to 117647 (space:guard-tower), seen from the East Gate 120219. Acceptance: the old model Bree_East_Gate_Tower.glb is drawn nowhere; a round stone tower with an open railed top stands over 117644 to 117647 and one low kit guardhouse over 117641 to 117643, its door at 120219 north; the inside of the seven rooms and their ways are unchanged; the tower leaves the gate room free below the eaves. Named check: tests/space_shell_smoke.gd tower_checks() after the bake, with tests/test_gate_tower.py. Review 2026-12-23: land with fixes, all cured on the branch.

Capture rooms: 120219

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_gate_tower.py, space_shell_smoke
- remaining: height in the game
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
