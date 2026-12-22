---
id: "MAPEDIT.70"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.70"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.70 — 8104 Beneath the Hill an instance

## Request

Request: the user, 2026-10-18, verbatim: "8104 should be instance".
Rooms / stable keys: 8104 Beneath the Hill, cave:mume:5097184 (8104, 8101, 8102, 8103 Crumbling Passages), entered from 8099 Circle of Stones by its hidden way down.
Expected result: an instance entered from 8099's way down, its icon a hole or opening under the stones.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: mapedit8 (height/mapedit8), with MAPEDIT.63/64.
Before: a rule miniature entered by the way down (icon stair, at 8099's stairwell). Edit: a hand entry (tools/place_by_hand/mapedit8_extras.json) display portal, icon shaft (the rim of a hole at 8099's stairwell: "This entire hill seems to be hollow"). The rooms stand in the instance's own frame as before; their ways meet inside it.
Undo: drop the entry from the spec and reapply.

## Result and handoff

Focused checks / found refresh / bake: the mapedit8 batch report. Visual acceptance: not inspected. Status: needs-verification.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
