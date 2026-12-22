---
id: "MAPEDIT.170"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.170"
owner: "unassigned"
closed: "2026-12-02"
---

# MAPEDIT.170 — Rivendell instance: rooms placed along their exits, no stacked tiles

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

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): not edited: the record has only its title (no request words, no rooms; filed 2026-10-29 from the user's look at exits package 3), and Rivendell's instance has been relaid since (MAPEDIT.854/861-874 legend homes). Left 2026-11-19: needs the user's words or a picture of the stacked tiles to know which rooms; a clashes probe (geo.gd clashes) of the instance would find them. Visual acceptance: pending.

## Reopened 2026-12-02 (FIX.791 step 7)

Its last outcome said "not edited: the record has only its title", yet it was closed as done. A ticket that was not done stays open.

## Question for the user

- Filed 2026-10-29 with only its title ("Rivendell instance: rooms placed along their exits, no stacked tiles"), no words and no rooms. Which rooms of the Rivendell instance stand wrong, and is it still wanted after the later Rivendell edits?

## Closed 2026-12-02

The user: "Not sure, close the ticket." Filed 2026-10-29 with a title only and no rooms; the later Rivendell edits stand.
