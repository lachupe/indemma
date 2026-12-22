---
id: "MAPEDIT.14"
kind: "mapedit"
status: "done"
priority: "P3"
area: "geometry/presentation"
legacy_id: "MAPEDIT.14"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "611-631"
closed: "2026-10-12"
---

# MAPEDIT.14 A Grey Havens roof floats high over walls that came down: the roof kept its height in a miniature

## Current triage

Explicit completed item; MAPEDIT.14 additionally has off-screen pictures and map-wide roof-fit measurements. Preserve regression/decision links in history.

Evidence: ["TODO.md:611 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 611–631

- **MAPEDIT.14 A Grey Havens roof floats high over walls that came down: the roof kept its height in a miniature**
  *the user, 2026-10-06, screenshot on Lhun Street (#104481, mume 1356467, 25,-80, in patch:mume:10231973, a hand
  portal space, storey 0)*: "I think this is because of the miniature usage. The roof stayed high, walls got lowered".
  In the picture a building's curved elven slate roof hangs in the air well above the top of its walls (the carved
  open-sky wall and the windowed house wall beside the street, at their usual height), with open sky between. The
  user's reading: inside the Havens' miniature the walls are drawn at the space's scale while the roof (MapRoof) keeps
  the full-size height. To triage: whether MapRoof takes the room's wall height from the scaled sides or from an
  unscaled storey height inside a miniature; the same in Bree and Ost-in-Edhil's spaces. Seen in the tripo-trial
  worktree, whose only wall change is the elven wall pieces' look (same 4 x 4.15 module), so not caused by it
  (unconfirmed on main). Owner: a fresh worker.
  **Fixed 2026-10-08 (branch walls; seen off screen).** Not the miniature: the roof in the picture is the Stables'
  (104483), a room a hand drew at half a cell by half in the Havens' patch. A room drawn smaller than its cell has its
  walls lowered with it (MapLayout.scale_of(): the square root of its area, 2.2 units for the Stables), while the
  window laid its lid at the full height (MapWindow.lid_transform() scaled it east and north only), and MapRoof.fit()
  also read the hidden full-height copy of the wall a larger room beside it shares with it. Now the lid is laid as low
  as its tallest room and fit() leaves out the copy nobody sees. Map-wide 17 lids stand over rooms drawn lower, all 17
  at full height before, 0 after (tests/buildings_smoke.gd, lid_fit_checks()); built in the window, every town's lids
  (355, the miniatures' too, tests/roof_fit.gd in tests/town_sides_smoke.gd): 15 hung 1.4 to 2.5 units over their walls
  (the Grey Havens 5: the Stables, the Bakery, the Courier Service, the Guard's Mess Hall, the Spicy Swordfish House;
  Fornost 9; the Stables 760), 0 after. The miniatures' own lids were sound (they are drawn at the miniature's scale
  with their rooms). Pictures: /home/aza/mume/captures-2026-10-08/walls/MAPEDIT14-*. Left: FIX.101 (fixed since, FIX.103).
