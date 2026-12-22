---
id: "FIX.222"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.222"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.222 — Inventory Room drawer: a person shown as an item card
## Goal and scope

The user, 2026-10-16 (the FEAT.25 look): in the inventory window's Room drawer ("In this room"), hovering a
person -- the mob "steward" -- showed an item card: the bundle picture, category "Miscellany". The card also
covered the row's "Mob" badge.

Cause: the drawer's rows are `ItemSlot` cells with role `recipient` (`src/runtime/hud/item_slot.gd`), and every cell's
custom tooltip came from `InventoryWindow.tooltip_for()`, which always built `ItemTooltip` from the row's name.
Godot places a custom tooltip at the pointer, so it lay over the row and its badge.

Owned paths: `src/runtime/hud/inventory_window.gd`, `src/runtime/hud/item_slot.gd`, `src/runtime/hud/inventory.gd`,
`tests/inventory_smoke.gd`.

## Acceptance

- Hovering a person in the Room drawer shows the figure card the 3D hover card shows (`HoverCard.describe()`):
  name, what they are doing or fighting, mobs.json facts (left out in Discovery mode), when met; a group
  member's pools; a player's class. No item card, no "Miscellany".
- The card stands beside the row (right of it where the screen has room, else left), leaving the badge visible,
  and goes when the pointer leaves the row or the window closes.

## Validation

`tests/inventory_smoke.gd` (steward row, card lines, mobs.json alignment line, Discovery mode, group member,
card not intersecting the row); `tools/quick_gate.sh inventory_smoke`. Live: the user hovers people in the
Room drawer in a real session.

## Decisions and evidence

- Fixed in the window rather than in a new popup class: a top-level `PersonCard` panel child of the window,
  shown on the row's `mouse_entered`; `tooltip_for()` returns null for `recipient` cells and their
  `tooltip_text` is empty, so Godot shows no item card. It reuses `HoverCard.describe()` and `HoverCard.WIDTH`
  wrapping, so the two cards cannot drift apart.
- The lines come from `Inventory.person_lines(id)` (Room.Chars id): `ctx.session.room_chars`, the
  `RoomOccupants` mob database and `GroupState`, with Discovery read from the HUD's `MobPanel` as the hover card does.
- The card shows on entering the row without the hover card's rest delay (it is a list, and the card follows
  the row under the pointer as the drawer redraws).
- Also: the storage search placeholder "Search this location…" was clipped to "Search this loca…"; now
  "Search…" (the ground keeps "Search ground…").

Closed 2026-10-25 by test: inventory_smoke (a person in the Room drawer has the figure card with mobs.json facts, none in Discovery mode, group member too, no item card, beside the row, gone on mouse exit), map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-16 (Europe/Riga)
Commit: mume3d claude/fix-inventory-dialog 40f6af079 (src/runtime/hud/inventory_window.gd, item_slot.gd, inventory.gd, tests/inventory_smoke.gd)
Implemented: Room drawer rows show the PersonCard (HoverCard.describe() lines) beside the row; no item card for people; search placeholder "Search…"
Validation: quick_gate.sh --base=origin/main inventory_smoke PASSED on 40f6af079 (4/4: scripts_compile, architecture, overlay_source, inventory_smoke 244 checks), log /tmp/mume3d-gate-491065
Next action: none; the user looks at the card in a real session
Blockers / unverified: how the card looks on screen and its place beside the drawer (not rendered: headless only)
Proposed TODO / changelog text: Inventory: hovering someone in the Room drawer shows their figure card (as the 3D hover card), beside the row; it had shown an item card ("Miscellany") over the Mob badge (FIX.222).
