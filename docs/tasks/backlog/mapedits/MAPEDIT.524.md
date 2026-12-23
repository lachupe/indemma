---
id: "MAPEDIT.524"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
---

# MAPEDIT.524 — Greenway temple (MAPEDIT.363 follow-up): the footing is a flat grey slab sticking out beyond the temple model, not draped on the ground

## Request

Request: the Greenway temple's footing is a flat grey slab sticking out beyond the temple model; it should not stick out and should follow (drape on) the ground (the user, relayed by the main coordinator).
Rooms / stable keys: In Front of an Ancient Temple 120738 (the model stands west of it), Entrance of an Ancient Temple 120745; see MAPEDIT.363.
Expected result: no slab visible beyond the model's walls; the temple stands on the ground as it lies.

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

Source 2026-11-07: the main coordinator, from the user's look at batch A's temple (MAPEDIT.363: Temple_Ancient_Stone west of In Front of an Ancient Temple 120738; the Cluttered Tomb instance from Entrance of an Ancient Temple 120745). The Greenway session is archived, so this comes to the map-edit coordinator, batch E5.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. Land under and around 120738 is flat 18.7 to x 201.5, falling to 15 west; portal model Temple_Ancient_Stone. Slab absence rests on code reading only. guard: none Owed: a picture after the next bake (MAPEDIT_524:120738:orbit:270:0.5:45).
