---
id: "MAPEDIT.81"
kind: "mapedit"
status: "blocked"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.81"
owner: "House kit"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/house-kit-all-1223"
worktree: "mume3d-fornost-walls-1223"
stage_note: "Reserved by House kit (agreed with Mapedits and Stabilize, 2026-12-24); work starts after the cities package has landed"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-fornost-walls-1223", "branch": "feat/house-kit-all-1223", "started": "2026-12-23T23:56:37Z"}
---

# MAPEDIT.81 — Isengard: the gates north of Before the Gates of Isengard (18516), and the guard tower entrance one west of there

## Request

Request (the user, 2026-10-20, verbatim): "18516 1n of it are the gates of isengard / 1w n is the entrace to its guardtower or so / We need an isengard tower model"
The user (2026-10-21), verbatim: "Orthanc is behind the 18516, to the north of it."
Rooms / stable keys: 18516 Before the Gates of Isengard (mume:10199304, ROAD); the room one north of it (the gates, name to read from the map); the room reached by west then north from 18516 (the guard tower's entrance).
Expected result: the room north of 18516 drawn as the Gates of Isengard (a gate in the ring wall, not an ordinary road cell); the room west-then-north drawn as the entrance into a guard tower beside the gates, with the tower standing over it. Orthanc stands north of 18516, behind the gates, visible beyond them from 18516. The models are FEAT.72; until it exists use the nearest fitting tower piece and note it as a stand-in.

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

**2026-10-24 audit:** blocked by FEAT.72 (FEAT.72.md:15-23 cites it).

## Landmark and model request check (2026-12-12)

The user asked (2026-12-12): "Landmark ticket present? Model request present?" Status left unchanged.

- Landmark ticket: yes, in part. FEAT.137 (landmarks plan; D3 Isengard is one room, T9 Isengard: ring wall, Orthanc, the dike, the Crack, the east arm) and FEAT.152 (lore study, Isengard and Orthanc entry) carry Isengard as a landmark; no landmark ticket is specific to the gates and the guard tower beyond this one.
- Model request: the ticket is FEAT.72 (Isengard tower models: Orthanc north of the gates, and the guard tower at the gates), open. docs/model-requests.md has no row for an Isengard gate, guard tower or Orthanc model (searched Isengard, Orthanc, tower); a row should be added by FEAT.72 through indemma-request-model.

## Note 2026-12-22

2026-12-22: the stand-in gate arch at 18516 is taken out again (89250b8e59): it stood loose on open ground, against the user's rule of 2026-12-17 'Never put a single archway anywhere. Never' (ADR 0427). Open: the gates of Isengard in a ring wall and Orthanc behind them, both waiting for the models of FEAT.72. The guard tower's entrance stays in the package. Visual acceptance: pending.

## Aligned with House kit 2026-12-24

House kit takes this (board b7f5e1fe8dc4); nobody else starts it.
