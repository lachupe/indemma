---
id: "LEGACY-the-redhorn-pass-and-the-great-gates"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "LEGACY-the-redhorn-pass-and-the-great-gates"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6719-6728"
---

# The Redhorn Pass and the Great Gates

## Current triage

Old Gate-in-world and bake timing choices were superseded by Oct10 miniature/combined bake. Reconcile the remaining trail/crevice question with MAPEDIT.8; do not present answered questions as user blockers.

Evidence: ["Current decisions: pending choices; MAPEDIT.8 and MAPEDIT.13 task records"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6719–6728

- **The Redhorn Pass and the Great Gates** (MAPEDIT.8 to 11, 13; pictures captures-2026-10-08/mountains/mapedit*):
  (1) *The Great Gates seen from below.* It stands in the world over the Threshold now, but a storey over the body's
  is not drawn (FIX.114). Options: (a) draw the room over a way up from the rooms BESIDE that way's room (from the
  dale, 16292: the gate over the stair), not from under it; (b) draw it always, its floor cut open over the body;
  (c) a gate model on the cliff over the Threshold (a prop), the room itself drawn only when stood in.
  (2) *West of Mountain Trail (15279)* its words have "rock walls rising high to the west and north", and the cell
  west of it is the fall "Bottom of a Crevice" (15252), which 15251's fall rolls DOWN into. Raise the land there as
  a wall (the trail's words), or sink it as a crevice (the fall's)? It decides the bake's entry (MAPEDIT.8 b).
  (3) *The serpentine wants a bake* (MAPEDIT.8: five more drops, a new `walls` list, one order): bake the Redhorn
  alone now, or with the next bake when the layout is final?

## Handoff

### 2026-10-15 bake-mapedits (batch bake-mapedits: MAPEDIT.8, 9, 10, 11, 19, 23, 27, with MAPEDIT.16/18's land parts and LEGACY-the-redhorn-pass-and-the-great-gates; branch worktree-agent-a912028c11e0dbb07)

The one combined land bake (tools/world_bake.py into data/world, the user's approval of 2026-10-15), then tools/found_refresh.sh (found.json byte for byte as it was: nothing to refresh). Bake log, movers and scratch bakes: <mume>/storage/scratch-bake/bake-mapedits-2026-10-15/ (movers-tickets.txt: the rooms these inputs move; movers-drift.txt: what main's unbaked found footprints since 2026-10-11 move). Pictures (off-screen, xvfb-run, Forward+, shipped layers): <mume>/captures-2026-10-15/bake/<view>-before.png / -after.png.

State: done (reconciled; no user question left here). (1) The Gates seen from below: superseded by the East Gate
miniature (2026-10-10, MAPEDIT.13). (2) West of Mountain Trail: decided in MAPEDIT.11's sense, the wall (the trail's
words), the fall Bottom of a Crevice read as a crack in it; built in this bake (raises with `through`, MAPEDIT.11).
(3) The serpentine's bake: done with the combined bake of 2026-10-15 (MAPEDIT.8). The look is MAPEDIT.8/10/11's.
