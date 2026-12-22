---
id: "FIX.225"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.225"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.225 — Room panel shows the previous room's description (MAPEDIT.45 item 4)
## Goal and scope

MAPEDIT.45 item 4: walking offline, the room panel showed the new room's name and #id but the previous room's description
(seen 2026-10-16 at 116257, 8258, 8349). Cause: InfoBar.show_room() set the words and the tooltip but cut them into the
flow's label (`description.text`) only on a toggle or a resize (_refresh_description). Fix: show_room() calls it.
Paths: src/runtime/hud/info_bar.gd, tests/panel_description_smoke.gd.

## Acceptance

- Name, id and description in the panel always come from the same room.

## Validation

tests/panel_description_smoke.gd (three rooms, description on).

## Handoff / resume

Implemented: one call in show_room. Next action: none.

## Decisions and evidence

- Closed 2026-10-25 by test: panel_description_smoke (three rooms with the description on: the panel's name and description are each room's own), fast tier passed on 9bbb62649.
