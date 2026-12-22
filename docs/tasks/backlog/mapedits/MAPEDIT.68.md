---
id: "MAPEDIT.68"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.68"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.68 — 8195 On a River and 8196 River grown to meet

## Request

Request: the user, 2026-10-18, standing at 8195 On a River, verbatim: "this room (to the east, missing room actually) needs some fixing. Make current room 1.5 as long or so and eastern actual room also 1.5 long to the west. Make them meet and connect to cover this space".
Rooms / stable keys: 8195 On a River (MMapper 441,-53; laid at 440,-53 by MAPEDIT.49), 8196 River (443,-53); 8194 west, 8202 north of 8196, 8197 east.
Expected result: 8195 covers x 439.5-441.5 and 8196 x 441.5-443.5, meeting at 441.5 (the coordinator's reading of "1.5 or so" and "make them meet").

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: mapedit8 (height/mapedit8), with MAPEDIT.63/64.
Edit: tools/place_by_hand/mapedit8_extras.json: 8195 at (440.5,-53) size 2x1, 8196 at (442.5,-53) size 2x1 (was 1x1 at 440 and 443); 8195 left out of mapedit49_bridge_ledge.json so that its reapply keeps the new line.
| room | before | after | exits after |
|---|---|---|---|
| 8195 | (440,-53) 1x1 | (440.5,-53) 2x1 | east 8196 meets (was a jump); west 8194 meets |
| 8196 | (443,-53) 1x1 | (442.5,-53) 2x1 | west 8195 meets; north 8202 meets; east 8197 meets |
Undo: drop the two rooms from the spec and reapply it (and put 8195 back into mapedit49_bridge_ledge.json).

## Result and handoff

Focused checks / found refresh / bake: the mapedit8 batch report. Visual acceptance: not inspected. Status: needs-verification.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
