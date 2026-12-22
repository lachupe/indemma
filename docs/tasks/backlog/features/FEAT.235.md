---
id: "FEAT.235"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.235 — Type scale: six named sizes, floor 10
## Goal and scope

Nine font sizes are in use (9, 10, 11, 12, 14, 15, 16, 18, 20) and two controls sit at Godot's default 16 px beside 11 px buttons (the shop spin box, the inventory "Room (5)" button). Six named sizes in `HudStyle`: TINY 10, SMALL 11, BODY 12, TITLE 14, WINDOW 16, HERO 20; floor 10.
Files: hud_style.gd, inventory_window.gd, character_sheet_window.gd, trade_window.gd, shop_window.gd, skill_picker.gd, room_details_window.gd, info_bar.gd, item_slot.gd.

## Acceptance

- No numeric font size in `src/runtime/hud/` outside hud_style.gd; nothing under 10; no control at Godot's default 16.

## Validation

A grep-style rule test for numeric sizes; shots of shop and inventory.

Source: Fable UI/UX review 2026-11-12, T10. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions (decided by Fable, 2026-11-12, user asleep)

1. The room name TITLE 14 bold (was 15); skill_picker's names TINY 10 (was 9); a call's banner WINDOW 16 bold (was 18;
   HERO is the start screen's alone); the start screen's title HERO 20.
2. A size a file keeps of its own is an alias of a named one (`const NAME_SIZE: int = HudStyle.TITLE_SIZE`), never
   arithmetic on one; a size in pixels is a float or named _PX (money_view COIN_PX).
3. The rule is a Python test that forbids a numeric font size in src/runtime/hud/ outside hud_style.gd
   (tests/test_hud_type_scale.py); leftovers would be a named exception list with reasons (none). The minimap's
   zoom-scaled letters are computed and stay out of it.

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-3 worker)
Commit: fix/ui-package-3 (stacked on fix/ui-package-2)
Implemented: the decisions above; inventory's controls SMALL, its search fields BODY, its room heading BODY; item rows
BODY/SMALL/TINY; room details SMALL/TINY; key hints TINY. The 16 px default controls were themed to SMALL by FEAT.233.
Validation: tests/test_hud_type_scale.py; quick_gate + handover_check on arch; shop and inventory pictures in
storage-notes/ui-package-3-2026-11-12/.
Next action: morning look at the shop, the inventory and the skill picker's names at 10.
Blockers / unverified: none
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by d92870c80 and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
