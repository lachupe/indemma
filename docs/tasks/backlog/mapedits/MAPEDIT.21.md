---
id: "MAPEDIT.21"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.21"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "357-365"
closed: "2026-10-15"
---

# MAPEDIT.21 The statuary door of A Great Hall (34276 south, to 38018) needs its own model

## Current triage

Door model implemented on both statuary doors; presentation acceptance remains unverified.

Evidence: ["TODO.md:357", "CHANGELOG.md:1361 2026-10-10"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 357–365

- **MAPEDIT.21 The statuary door of A Great Hall (34276 south, to 38018) needs its own model** *the user, 2026-10-09:
  "The statuary door model must be replaced :)"*. A hidden door named "statuary": today the wall's own slab turning on
  its hinge, with a plain timber leaf and trim laid on the face it opens from (RoomDoors.dress_one_sided()), all built
  in code. Wanted: a model, a door hidden among statues in the dwarven hall (for the Meshy list, with the room's words
  and its culture), and every door named "statuary" drawn with it. Likely a FEAT: door models by the door's name.

  - **Decided 2026-10-09** (the user): a table of door models by the door's name (data/door_models.json), "statuary"
    its first entry; further names one entry and one generated model at a time, each with the user's yes on the cost.
  - **Done 2026-10-10** (branch statuary-door-model): the statuary door model made (about 21 Meshy credits, the user: use this one) and drawn on both doors; history in docs/history/todo-done-2026-10.md.

## Handoff

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.21.
Pictures: MAPEDIT.21-34276-eyes-s, -34276-eyes-s-after, -34276-orbit-s, -38018-eyes-n.
Reading: looks right: the statuary door is the carved relief of a dwarf in an arched panel with runes under it, set in A Great Hall's (34276) south wall.
State: needs-verification. No edit; undo: none.

### 2026-10-15 the user's look (session mume-cf)

Accepted in the game: "statuary is nice". Status: done.
