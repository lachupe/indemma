---
id: "MAPEDIT.1636"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Offset the crossing east per Plank-study.png, with 10 m of 1.8 m boards on muddy banks across 8 m of water, open east tracks and narrow northern approach above the lane."}
topic_plan: "self"
fast_check: "Compare solved layout, water and route geometry"
deep_check: "Inspect full approaches after package bake"
---

# MAPEDIT.1636 — Tharbad short eastern planks and lower channel

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- <The requested change and how to see it, including nearby geometry that must remain correct.>

## Validation

Capture rooms: <room numbers for manual entries>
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

## Acceptance

Capture rooms: 11526 11527 11573 11575 11592 11590 User approved the drawn concept on 29 December, “Ok, lets go with this concept!” See storage/topics/tharbad-29/state.md.

## Acceptance

- Offset the crossing east per Plank-study.png, with 10 m of 1.8 m boards on muddy banks across 8 m of water, open east tracks and narrow northern approach above the lane.
