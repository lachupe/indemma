---
id: "MAPEDIT.1239"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-11-28"
---

# MAPEDIT.1239 — 11214: house to the east stands on broken terrain, a secret exit down shows as pegs, and the house door is not reached by open

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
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

## Request and captured context

The user, 2026-11-26 (on main 916e5257e, after batch H houses steps 5/7/8), for the house session: "room 11214, i can see house to the east, broken terrain below it AND secret exit down pegs. And this houses door does not reach on open command".

Three faults at 11214:
1. The house model east of 11214 stands on broken terrain (no flat socket pad under it; FEAT.271 says every open-world house sits on a flat pad).
2. The secret exit down from 11214 is visible as pegs (a hidden way must stay hidden until found; nothing drawn for it).
3. The house's door is not reached by the open command: opening the door does not act on the drawn door (door leaf / way binding of the house model's door, cf. FIX.597, FEAT.324).

Links: FEAT.271 (houses), FEAT.297 (distance dial), FIX.665 (hand fronts and buried doors).

Capture rooms: 11214
