---
id: "FIX.458"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: c9cfe7a55 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.458 — Settings: the Keys tab is a page or is gone; Graphics notes in plain words
## Goal and scope

The Settings "Keys and aliases" tab is an empty page with one button "Keys and aliases..." (`16-settings-4-keys.png`): embed the editor or drop the tab and keep the menu entry. Graphics notes use developer wording ("Ring 0's triangles: 4x4 keeps cliffs sharp"): each note says what the player sees change.
Files: settings_window.gd, keys_dialog.gd, graphics_dialog.gd.
Developer-word hiding in the same notes is FIX.454 (T7).

## Acceptance

- No tab holds only a button.
- Each Graphics note says what the player sees change.

## Validation

A rule test over the Settings tabs; shots of the Keys and Graphics tabs.

Source: Fable UI/UX review 2026-11-12, T16. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions (decided by Fable, 2026-11-12, user asleep)

- Keys tab: the KeysDialog editor is the tab's page (embedded as the Graphics page is, head hidden); the menu entry (now "Settings › Keys and aliases", no ellipsis), "#keys" and Ctrl+Shift+Esc (the Locked fallback, also with bindings broken) open Settings on that tab; the editor is not shrunk.
- Graphics notes, each saying what the player sees change: Preset "Sets scale, frame cap, shadows, props, trees and land detail at once"; Render scale "Applies at once; lower is faster and softer"; Model textures "Sharper buildings and things; applies on restart"; Character textures "Sharper player characters; applies on restart" (Compatibility: "This renderer always draws Low"); Full-quality textures "Sharper textures everywhere, four times the memory; applies on restart"; Shader warm-up "Fewer stutters the first time a place is seen; applies at the next start" (overridden: "Set for this run"); Small-prop detail "How far off small things are drawn; rooms drawn from now on"; Trees "Fuller, more varied trees; trees drawn from now on" / Classic "Simple low-poly trees; trees drawn from now on"; Tree shadows "Trees cast shadows; none while Shadows is Off"; Land features "Boulders, scree, crags and ruins the room words name; rooms drawn from now on"; Barrier detail "Thickets and hedges; Light draws fewer stems and no scrub; rooms drawn from now on"; Land detail "Looks the same either way; Off is slower" (Compatibility: "This renderer draws the ground live"); Land mesh "Ground shape near you: 4x4 keeps cliff edges sharp, Adaptive is sharp only at cliffs, 2x2 and 1x1 are coarser and faster". Technical tails (FSR, tuned woods, INDEMMA_TREE_TRIAL, command-line overrides, Meshy models) only with Developer on. Row labels and drop-down words unchanged.

Fable's check (2026-11-12, user asleep): no must-fix; the embedded editor takes the tab's width (no sideways scroll) and Press… ends when the tab is hidden. Left as a note: the bindings list does not fill the tab's height.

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

### 2026-11-27: absorbed into FEAT.367

The keys and settings windows are laid out again on the one bindings list of the client-language effort (FEAT.367, after FEAT.365). FEAT.367 checks what is left of this ticket against main first.
