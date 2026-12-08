---
id: "FIX.857"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "f958ba017457 2026-12-04"
asked_user: "2026-12-08 f958ba017457 93690d8fc55edea6 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
---

# FIX.857 — UI package polish: the 13 minor points of the picture verdict of 2026-12-03
## Goal and scope

The picture verdict on the UI package (FEAT.475), 2026-12-03 (`<storage>/ux-1203/VERDICT2.md`; pictures in
`<storage>/ux-1203/pictures/after2/` and `after4/`), listed 13 minor points. None blocked the landing; each is fixed here,
judged on the whole window, not the line named. The verdict's minimap blocker is void: the user ruled "Dialogs may cover
minimap" (ADR 0235).

| # | Window (picture) | Point |
|---|---|---|
| 1 | Shop (after4/windows/window-shop.png) | No purse and no count or total in the foot; 450 px of empty body offline |
| 2 | Characters (after2/account/account-chars.png) | Sits hard against the right edge |
| 3 | Characters, long list (account-long.png) | "Class and level" shows bare numbers (29, 41) where the class is missing |
| 4 | Creation (after2/startup/creation.png) | "Discovery and settings" ragged: heading cut at the foot, "Minimap" label floating, a full-height scrollbar beside a short form |
| 5 | Creation (creation.png) | Portrait cards captioned 2/2/1 unevenly |
| 6 | In game (after2/startup/in-game.png) | Avatar HP bars show empty dashes offline |
| 7 | Character sheet (after2/sheet/sheet-filled.png) | The purse's last coin half hidden by the scrollbar |
| 8 | Character sheet, unknown (sheet-unknown.png) | Name line "o --" |
| 9 | Settings › Interface (after2/settings/settings-interface.png) | "Reset palette" alone in the label column |
| 10 | Effects (after2/effects/effects.png) | Trouble words (Hungry, Poisoned, "Wounds 2") tight against their rings |
| 11 | Effects (effects.png) | Two troubles show only an icon, no word (a red limb, "NQ") |
| 12 | Effects frame (effects-frame.png) | "70/120" sits on the bar's edge, half on red, half on dark |
| 13 | Trophies (after4/windows/window-trophies.png) | Refresh shown dim beside "No trophies listed yet · Refresh" (two Refresh) |

## Acceptance

- Each point is gone in a fresh capture of its window at 1280x1040; nothing else in those windows got worse.

## Validation

quick_gate; the capture sets named above, judged by a verifier against this table.

## Answer 2026-12-04

The user, on the two questions of slice 1 (relayed by the coordinator):
- Point 6, the avatar's bars before MUME has sent any figures (offline): "Keep the dash (Recommended)". No change: the
  empty troughs with the dash in the hit points bar stay; settled by the user.
- Point 4, the creation form scrolling at 1280x1040: "Move it beside (Recommended)". The Discovery section moved under
  Body, beside the 440 px figure preview, so the whole form fits at 1040 tall with no scroll.

## Handoff / resume

Updated: 2026-12-03 (CET)
Commit: none yet
Implemented: nothing yet; ticket filed from the verdict.
Validation: none
Next action: one branch, the 13 points in order, then the capture sets.
Blockers / unverified: none

Slice 1 (2026-12-04, branch fix/ui-minors-857): the 13 points, at their sources.
- 1 Shop: the head says "Purse" before its coins or dash (a bare dash beside the close button read as a minimise
  button); the foot's total always stands beside the count on For sale ("= —" until a priced row is picked); an empty
  list's line takes the list's place and, where the list fills a tall body, stands in its middle
  (ActionReceipt.show_empty(), every list window's one empty state).
- 2 Characters hard right: settled by ADR 0235 (the window area starts right of the player's frame; a window stands in
  the middle of that area) and 0caef9a93 (Hud.window_left() counts only what shows: before login the start windows
  stand in the middle of the screen).
- 3 Class and level: "Level 100" where MUME gives no class (AccountScreen.class_word()); the pane's Level row keeps the
  bare level (level_word()), its class standing under the name.
- 4 Creation: the "Discovery" words at the section's first line (add_field(tall)); a choice row's picker right after
  its words, both choice rows' pickers in one line (DiscoverySection.choice_row()); one row of portrait cards in sight.
  The form still scrolled at 1040 tall: see the answer and slice 2.
- 5 Portrait cards: no caption (the catalogue's variation number counts within a class: "2, 2, 1"); the tooltip names
  the portrait.
- 6 Offline bars: see the answer (keep the dash).
- 7 Sheet purse against the bar: the theme's ScrollContainer gap (metrics margins.scroll_bar, 6 px; UiTheme.write() and
  assets/ui/hud_theme.tres), for every scroll body.
- 8 Sheet "o —": the lead names the character from its profile (its MUME character, else the profile's name) until
  MUME does; the hollow dot still says MUME has not.
- 9 "Reset palette": a settings submenu's other entries stand under the line in the control column
  (SettingsWindow.row()'s `under`), never in the words' column.
- 10 Trouble words: WORD_GAP = RING_OUT + HudStyle.GAP (was GAP_ROW).
- 11 Icon-only troubles (a light wound, No quit): settled by the user's rule in FEAT.412 ("If important affect with
  additional text. Like grievous wounds or critical"), ADR 0184's `word` column: a light wound and No quit carry no word.
- 12 "70/120" across the fill's end: the bar's figures carry a 3 px dark outline (VitalBar.shadowed()).
- 13 Trophies' two Refresh: the empty line names Refresh only while Refresh can be pressed.
Checks: shop_window_smoke (purse word, total), inventory_layout_smoke (profile name), character_sheet_smoke (purse clear
of the bar), settings_window_smoke (Reset palette in the control column), trade_windows_smoke (Refresh named only
while on).

Slice 2 (2026-12-04, branch fix/ui-minors-857): the user's answers. Point 4: Discovery and the start's rows (Start from,
Profile, Copy and its note) stand in the creation form's grid under Body, beside the stage; the "Discovery and settings"
heading went with them. The start's rows moved too: with only Discovery beside the stage, the estimate left the form a
few pixels from its room at 1040 tall. A choice row's words take what its picker leaves and wrap in the narrow column.
Point 6: settled by the user, no change. Check: profile_creation_smoke, the form needs no scroll at 1280x1040 and
the Discovery section stands beside the stage. All 13 points done or settled. Next: the capture sets.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no room picture can show this: the ask is 13 HUD and window points (Shop, Characters, Creation, sheet, Settings, Effects, Trophies). No pictures were taken.
Missing view: UI capture sets of the 13 windows named in the table (after2/after4 views) at 1280x1040, each judged on the whole window
