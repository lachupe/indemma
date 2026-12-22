---
id: "MAPEDIT.853"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# MAPEDIT.853 — 96200: Precarious Ledge (3 rooms) and Gory Cave (2 rooms) become one drawn place (the user, 2026-11-16: single rooms or places of 1-3 rooms, just join them)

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

The user, 2026-11-16, asked whether the entrance's room joins its cave's drawn place: "If single rooms, just join them", then "Or 1-3 rooms".
The way in stands inside a drawn place (no land there), so today it is drawn with the free-standing rock entrance. Joined into one place
there is no entrance to draw between them. For a map-edit worker: one place for both sides, the rooms laid out by their exits; check the
way in from the world still has its entrance. From the entrances session (fix/entrance-shots-2).

## Batch 834 (map-edit coordinator, 2026-11-16/17)

Edit: tools/place_by_hand/feat92_hand_round.json: space:a-gory-cave turned down (it was FEAT.92's instance, the user 2026-10-23), so the Gory Cave's rooms are rooms of A Precarious Ledge's place; the layer's entry written as that spec states it (apply refused it as newer hand work: the old `display`). Undo: put back {"display": "portal"}.
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.
