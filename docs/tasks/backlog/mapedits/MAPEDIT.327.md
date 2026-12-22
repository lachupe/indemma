---
id: "MAPEDIT.327"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# MAPEDIT.327 — Log jam on the Anduin (105752, 105754, 111075): broken; rework as a bridge-like crossing, check the mapping

## Request

Request: The user, 2026-11-04: "The log jam is totally broken. I think it is even not mapped properly. There might be really two or three layers to this. Log jam is acting like a bridge. I bet it is correct in the eastern direction, but am not sure about the western one. I need to check that in the actual game. Anyhow, you can do whatever you want with it right now - it is totally broken and will be reworked."
Rooms / stable keys: space:log-jam-in-the-anduin-river: 105752, 105754, 111075 (one floor 5.30, riverbed 2.9-4.25).
Expected result: A crossing of the Anduin on logs, drawn like a bridge over the water, in two or three layers as the rooms say. Blocked on the user's live check of the western exits; until then free to change. Was FIX.366 cause C.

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

## The user's verdict (2026-12-12)

> "This one is complicated, close the ticket for now. I need to visit hte place"

Closed for now (parked by the user: he needs to visit the place first). Reopen when he has.
