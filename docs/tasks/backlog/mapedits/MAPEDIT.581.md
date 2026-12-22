---
id: "MAPEDIT.581"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# MAPEDIT.581 — 13289 Riverbluff Walk: unidentified green wavy strips on the east side; missing cliff south, iron railing, slope north

## Request

Request: Look question (user): 13289 Riverbluff Walk (Ost-in-Edhil) shows green wavy bumpy strips along the east side of the room (running on north-east). The user asks what they are and whether a model is missing. Words: narrow walkway on a bluff, fallen thousand-year tree hanging over the cliff to the south, wrought iron railing tangled in its branches. Missing lines: iron railing, cliff south, cliff top, slope north.
Rooms / stable keys: 13289 Riverbluff Walk (Ost-in-Edhil); data: planes_faces has only 13289 s: down; landform level 70.6, upper over 99129
Expected result: the strips are identified (capture + node names), the answer says what they stand for; if a stand-in for a missing model (hedge, ivy-grown wall, railing?) name the model; the Missing items cliff south, iron railing, slope north are drawn or listed as model requests

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.

## Edit and acceptance

Batch / shared handoff: unassigned
Map identity: current main map
Authoring frame / displayed frame: <fill when processing>
Edit / owned layer entries: identify the piece first (likely a grass-coated bank/lip between levels); then draw or request the missing items
Undo: overlay journal entries of this ticket
Undo restores: before values from the journal
Dependencies / unresolved choices: if it needs a new rule, file a FIX; census input for FEAT.277 (S6)

## Result and handoff

Geometry acceptance: not checked
Focused checks / batch quick gate: none yet
Found refresh: not needed
Visual acceptance: not inspected
Branch / SHA / dirty paths: none
Status / next action / blockers: open; next: process in a map-edit batch

Model request: `prop:wrought-iron-railing-run` (new, P3); the fallen tree is `prop:fallen-trunk-root-plate` in docs/model-requests.md (2026-11-15)

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
