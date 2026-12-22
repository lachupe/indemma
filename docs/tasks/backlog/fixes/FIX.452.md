---
id: "FIX.452"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.452 — Click targets: 24 px hit areas, 20 px room rows
## Goal and scope

Small click targets: Settings "x" about 8 px, room details Pin/Copy/JSON/x at 10 px, the three icons beside the room name about 12 px, the magnifier and menu glyphs top right about 12 px, room rows 16 px. Floor: 24x24 hit area in play, list rows 20 px, action cells stay 42.
Files: hud_style.gd (`bare_button`), settings_window.gd, room_details_window.gd, examine_popup.gd, zone_card.gd, mob_panel.gd, info_bar.gd, edge_menu.gd, gear_button.gd, room_list.gd, character_effects.gd.
Overlaps FEAT.189, FEAT.187 (more clicks on rows and cards), FEAT.42 (its group button meets the same floor).

## Acceptance

- No pressable control in the play HUD has a hit area under 24x24 (rows 20 high).

## Validation

A rule test walking the HUD tree for pressable controls under the floor; a live check per docs/manual/live-play.md (branch docs/live-play-manual): hit each icon and glyph named above.

Source: Fable UI/UX review 2026-11-12, T5. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions (decided by Fable, 2026-11-12, user asleep)

1. The 24 px floor covers the ticket's named targets: every "×", the room-name icons, the top-right glyphs, the gear,
   the effect icons (drawn 20, hit 24); room rows 20.
2. The hit area may exceed the drawing: a small glyph or picture centred in a 24x24 button keeps the look.
3. Status-line cells and HudButton pills stay 18 high as an explicit, reasoned exception in the rule test
   (`HudStyle.UNDER_FLOOR`, `TARGET_EXCEPTIONS`). The worker added the selected-variables line's Target and Door words
   (16 high) under the same reason: growing that line moves the action cells.

Open question ANSWERED, the user, 2026-11-12: grow the status line and the Target/Door line to 24 px. Done on
fix/ui-followups-1112: `Hud.STATUS_HEIGHT` and `VariablesLine.HEIGHT` are `HudStyle.HIT`, every status cell at least
HIT wide; `TARGET_EXCEPTIONS` is empty (decision 3's exception is gone).

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-2 worker, branch fix/ui-package-2)
Commit: fix/ui-package-2 (one squashed commit with FEAT.234, FIX.452, FEAT.239)
Implemented: see the commit message and the Decisions above; shots before/after in storage-notes/ui-package-2-2026-11-12/
Validation: tests/window_frame_smoke.gd, tests/hud_targets_smoke.gd, tests/test_hud_window_rules.py; quick_gate + handover_check on arch
Next action: land; morning live check by the user (docs/manual/live-play.md)
Blockers / unverified: no live check (user asleep)
