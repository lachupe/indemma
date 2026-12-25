---
id: "MAPEDIT.1249"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1249 — Bree, Towering Stable east of the Prancing Pony (117613-117615): floor drawn as a flat slate-blue sheet with a grey cross

## Request

Request: the user, 2026-11-27, on the FEAT.373 capture of the Prancing Pony from above (`p1-faded`: 117079, orbit, size 24): "whats wrong with the floor to the right?" East of the Pony's room the ground is a large flat slate-blue sheet with a lighter grey "+"-shaped patch, at noon and at night with all lighting off (not FEAT.373), and as a blue strip at floor level in `p1-pony-eyes`. Pictures: laptop `storage/feat373/night-off/p1-faded.png`, `noon-full/p1-faded.png`.
Rooms / stable keys: Towering Stable 117613 (245,-109), 117614, 117615 north of it; the Prancing Pony 117079 (moved a cell west by hand, FIX.117 (a), to clear the stable); Sign of the Prancing Pony Inn 117078.
Expected result: the stable drawn as a stable (floor, walls) per its words, judged on the whole room; nothing flat and untextured between the Pony and the stable.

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

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. today the cell east is stable 117613, roofed, four kit walls; no flat sheet found in data. Never worked before Owed: a picture after the next bake (MAPEDIT_1249:117079:orbit:0:0.9:24).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
