---
id: "MAPEDIT.69"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.69"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.69 — 109551 Mine Entrance an instance

## Request

Request: the user, 2026-10-18, verbatim: "109551 should be instance".
Rooms / stable keys: 109551 Mine Entrance, cave:mume:6255226 (10 rooms), anchor 8100 Rocky Hills east [door]; second way in 8227 Misty Mountains west (hidden) to 109558 Above a Mineshaft.
Expected result: a true instance entered through a cave mouth, both ways in working.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: mapedit8 (height/mapedit8), with MAPEDIT.63/64.
Found: the shipped layers (found.json, rule cave) already drew it as a portal (footprint "fit, cut to a model's", 2x2 cells at (439..440,-59..-58)); the found entry carried no `display`, so the layout chose it by fit. Edit: a hand entry (tools/place_by_hand/mapedit8_extras.json) display portal, icon cave, footprint pinned at the same 2x2 cells (24, 8; 32x32) so a refit cannot turn it into a miniature or a 4x4 block (a hand icon alone refitted it to 64x64). 8227's west way stays a crossing into the instance (not a portal model of its own).
Exits: 8100 east and 8227 west cross into the instance; inside unchanged. Undo: drop the entry from the spec and reapply.

## Result and handoff

Focused checks / found refresh / bake: the mapedit8 batch report. Visual acceptance: not inspected. Status: needs-verification.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
