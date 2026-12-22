---
id: "MAPEDIT.67"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.67"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.67 — Rivendell's icon two cells north of 7492 High Moors (2n and 2n+1e)

## Request

Request: the user, 2026-10-18, standing at 7492 High Moors with the Rivendell town icon in view, verbatim: "Rivendell should be placed 2n and 2n e (two rooms icon) of the current place".
Rooms / stable keys: patch:mume:10085070 (Rivendell, rule displaced, portal, anchor 7492 High Moors (386,-78) north, entrance 7996); 7487 High Moors (386,-77); the free cells (386,-76), (387,-76).
Expected result: the icon on the two cells two north of 7492 and two north one east: (386,-76) and (387,-76).

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: mapedit8 (height/mapedit8), with MAPEDIT.63/64.
Edit: spaces.json patch:mume:10085070 (a hand entry not owned by a spec) gets `footprint` {"at": [8, 32], "size": [32, 16]} (anchor frame units, 16 a cell, y north) and a line of evidence. Before: footprint "inside", a 7x7 spot at 7492's north edge (0, 4.5). After: footprint_by hand, the two cells (386..387,-76), both free; the model (Rivendell_House.glb) and Rivendell's inside untouched (MAPEDIT.33 out of scope).
Choice left open (picked the coordinator's reading): the anchor stays 7492 north (the rule's, from 7996's one-way south exit to 7492; MMapper's 7492 north is 7487), so the icon stands one cell beyond 7487, whose north side faces its west half. Moving the anchor to 7487's north would make the icon adjacent to its way in; not done, the words name only the placement.
Exits: every exit of 7492 and 7487 meets as before (probe); 7996 south -> 7492 is the one-way out of the instance, as before.
Undo: drop `footprint` and the 2026-10-18 sentence from the entry.

## Result and handoff

Focused checks / found refresh / bake: the mapedit8 batch report. Visual acceptance: not inspected. Status: needs-verification.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
