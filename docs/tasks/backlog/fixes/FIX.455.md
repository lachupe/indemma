---
id: "FIX.455"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.455 — Bottom block and figures hold still and read as pairs
## Goal and scope

The bottom block moves and misreads: with a target the cells shift 34 px right and dim (`14-click-armourer.png` vs `05-hud-shop-room.png`); "Target: - Door: -" is always shown, empty; "OB 23 - DB 25 - PB 24" reads as "23 - DB" because the dots sit closer to the next label; a 3D name label ("Innkeeper") shows through the cell row (`13-inn.png`).
Files: hud.gd (layout of the action block), action_buttons.gd, target_bar.gd, stats_bar.gd, the 3D label layer.
Near FIX.347 (label stacking), no shared code.

## Acceptance

- The cells keep their place whether a target is set or not.
- The empty Target/Door line is hidden.
- Lower-right figures group label and value as one pair.
- World name labels do not show through the cells.

## Validation

A rule test on the cells' rect with and without a target; a live check per docs/manual/live-play.md (branch docs/live-play-manual): click a mob, compare before/after; stand next to a keeper.

Source: Fable UI/UX review 2026-11-12, T8. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions (decided by Fable, 2026-11-12, user asleep)

- The cells' dimming with a target stays: it is the action model saying the skills are blocked or useless on that target (a do-not-anger keeper). Only the shift was the defect: the fight line wraps upward within the room symmetric about the screen's middle (or the cells' width, when the cells are wider), so the cells never move; the cells keep their one-row or two-row choice from the whole band.
- The variables line keeps its height; an empty pair ("Target: —", "Door: —") is hidden; with both empty nothing shows and nothing takes a click.
- OB/DB/PB keep the user's 2026-10-15 layout (names in a column at each cell's left, numbers right-aligned); each cell reserves three digits, a minus sign only once one has been seen for that figure (kept for the session); the "·" stands 8 px clear on each side, so the gap between pairs is wider than inside a pair.
- A nameplate whose anchor falls in the fight row's rectangle (grown 4 px) fades out over 0.25 s (no pop), only while the fight row shows; Nameplate class only, SteadyLabels untouched.

Fable's check (2026-11-12, user asleep): no must-fix; accepted the fight line wrapping in the symmetric room with the cells keeping their row choice from the whole band, and Nameplate.covered as a static Rect2 (allowlist reason). Left as notes: only the plate's anchor is tested (a wide name beside the cells may touch their edge); the first negative figure widens its cell once per session.

## Handoff / resume

Updated: 2026-11-12 (filed from the review)
Commit: none
Implemented: nothing yet
Validation: none yet
Next action: pick up, set owner
Blockers / unverified: none
Updated: 2026-11-12 03:30, ThinkPad UI-4 worker: implemented on fix/ui-package-4 (one squashed commit on main)
Implemented: see Decisions; tests tests/developer_words_smoke.gd, tests/bottom_block_smoke.gd, tests/menu_smoke.gd (no tab of one button), tests/graphics_settings_smoke.gd, tests/hover_card_smoke.gd
Validation: quick_gate + handover_check green on arch; before/after captures in storage-notes/ui-package-4-2026-11-12/ (arch)
Next action: land; morning live check (click a mob next to a keeper: the cells hold still and no name shows through them; room details and Settings Keys/Graphics with Developer off)
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by c9cfe7a55 and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
