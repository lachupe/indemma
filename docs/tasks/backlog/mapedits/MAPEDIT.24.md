---
id: "MAPEDIT.24"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.24"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "329-335"
closed: "2026-10-15"
---

# MAPEDIT.24 Buckland's North-Gate

## Current triage

Hand High Hay/gate entries implemented; hedge height and gate size explicitly unseen.

Evidence: ["TODO.md:329", "CHANGELOG.md:766 2026-10-10"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 329–335

- **MAPEDIT.24 Buckland's North-Gate** *the user, 2026-10-10, with a picture of 3088 Behind the North-Gate of Buckland
  (mume 102737): "The fence has no visible door or opening."* A low post-and-rail fence ran across the north side with no
  way through: the north exit to East of the Bridge (97501) is DOOR + ROAD, HIDDEN on 3088's side, and door_look() made
  it a fence (the words' "gate") whose gate bay a secret door draws as more fence. The words: "The High Hay runs down to
  the Brandywine here, a tall and thick defensive hedge"; 97501: "a gate in a tall hedgerow to the south - the High Hay".
  **Done 2026-10-10 by hand (branch mapedit24-buckland-gate)**: hand hedge-and-gate entries for 3088, 97501 and 2679, tests/buckland_gate_smoke.gd; history in docs/history/todo-done-2026-10.md.
  Unseen (nothing rendered): the Hay's height (1.4 times the band's), the gate's size (a field gate, 1.2 high) in it.

## Handoff

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.24.
Pictures: MAPEDIT.24-3088-play, -3088-eyes, -3088-wide, -97501-play, -97501-eyes.
Reading: looks right: a wooden field gate across the road in a gap of a tall, thick hedge of bushes; the High Hay runs on east of it along Old East Road (2679). The gate is low against the Hay (1.2 against the hedge's height): the size the record left unseen.
State: needs-verification. No edit; undo: none.

### 2026-10-15 the user's look (session mume-cf)

Accepted in the game: "3088 nice gate, done". Status: done.
