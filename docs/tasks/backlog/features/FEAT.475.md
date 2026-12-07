---
id: "FEAT.475"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "749bf731cf5f 2026-12-03"
prove_by: "list_row_smoke,tooltips_smoke,window_fit_smoke,test_hud_style_contract.py"
stage: "shots"
branch: "feat/ux-a-foundations"
stage_note: "Proof deferred: native core required; runs on the test machine. Recorded prove checks pass on 2bf649aade; standalone exit LEAK failure waits for FIX.986. Record-only handoff; no rerun."
---

# FEAT.475 — UI foundations: UI scale, one highlight, tooltips that name, list rows, size classes (UX review slice A)
## Goal and scope

Slice A (Foundations) of the Fable UI and UX review of 2026-12-03 (`<storage>/ux-1203/FINDINGS.md`, findings F1-F9,
P1; the guide is docs/current/ui-style.md). The user: "I want a clean, crisp interface with no bullshit and still
great looks." Owned: `src/runtime/hud/hud_style.gd`, `hud_palette.gd`, `hud_palette_presets.gd`, `window_place.gd`,
`ui_scale.gd`, `meter.gd`, `list_row.gd`, docs/current/ui-style.md, the ratchet tests. Slices B-F (start-up, HUD
corner, sheet, service windows, settings) use the helpers in their own files.

Fact and owner: none in docs/contracts/facts.json (an interface look, not a game fact); the UI scale's one owner is
`src/runtime/hud/ui_scale.gd:apply`, a window's size class `src/runtime/hud/window_place.gd:fit`.

## Acceptance

- One UI scale (View › Interface › UI scale; Auto grows half as fast as the window, ADR 0225), saved in map-loader.json.
- Windows' type one step over the HUD (ADR 0224): 16 / 14 / 13 / 12 / 11.
- Every button kind shows the same hover: brass edge and brass words (ADR 0227); Tree and ItemList rows look as ListRow's.
- One tooltip look; tooltips name, never explain (ADR 0226); tests/tooltips_smoke.gd and tests/test_hud_style_contract.py hold it.
- Helpers for the slices: HudStyle.rule(), list_head(), fact_rows(), tile(), pending(), GAP_*; ListRow; Meter;
  WindowPlace.fit(), bottom_band(), set_bottom_band(); UiScale.apply(). Window heads and feet draw their own rule.
- Ratchets in tests/hud_style_ratchet.json start at the day's counts and only fall.

## Validation

tests/list_row_smoke.gd, tests/tooltips_smoke.gd, tests/window_fit_smoke.gd (now also at the 150 % step),
tests/test_hud_style_contract.py; tools/quick_gate.sh.

## Decisions and evidence

ADR 0224-0227, decided by Fable 2026-12-03 while the user was away ("fable is decider for complicated things"); ADR
0195's numbers and ADR 0115 in part are superseded. Notes: `<storage>/ux-1203/slice-A-notes.md`.

## Answer 2026-12-03

The user, to all six (Q1-Q6), as Fable decided them: "ok". ADRs 0224-0227 stand as written.

Q3, amended by the user later the same day: "Actually i'd like to keep things like item stats, spells info, additional effect info and may be some more. For the normal UI - i am fine. Possibly we need to remove the tooltip that shows info where the props came from. Keep that for the room info details". So game-information hovers (item stats, spell and skill info,
effect info, mobs, figures) explain freely; plain UI controls only name; the props' provenance hover is gone from play
and lives in the room's details only. ADR 0226's "Amended by the user, 2026-12-03"; branch `fix/ux-tooltips-q3`.

Q4, amended by the user, 2026-12-03: "I actually was talking about one change previous review introduced - highlighting
"default" or "agreeable" choice". The highlight liked is the standing mark on a dialog's default or agreeable choice
(the primary's `focus` edge at rest, like the start window's "Play online"), not the hover; the hover stays as Fable
decided. Every dialog with a default marks it through one helper, `HudStyle.set_role(button, &"primary")` (ADR 0227,
"Amended by the user").

Q5, read again 2026-12-03 from the user's live account list (the coordinator's call): MUME's "retired" is a rent state
of a character that still plays (every character of the account showed it), so it is shown as MUME's word in the
Status column, neither dimmed nor sorted last; a time in the Delete column ("13 days") is when MUME deletes an idle
character (ADR 0227, the amendment's Point 2).

Q5, the user's own answer: "Adding filters by side (3 sides), by race and by class would be nice." -> FEAT.476. Q6: "Keep the line".

### The questions as asked

Decided by Fable while you were away; each can be overturned:

- Q1. The windows' type: one step over the HUD (titles 16, reading text 13, lists and controls 12, notes 11) instead of your 18 / 14 / 13 / 12 of 2026-11-30 (ADR 0195), list rows always at the controls' size. Keep, or back to 0195's numbers with only smaller rows? (ADR 0224)
- Q2. A UI scale setting (View › Interface › UI scale), Auto by default: the interface grows half as fast as the window (your 1040 px window: 115 % instead of 130 %). Keep, or today's growth with only the manual steps? (ADR 0225)
- Q3. Tooltips in play, only to name things (icon buttons with their key, effect icons, disabled controls' reasons, cut-off text, abbreviations), never a sentence of help. This changes ADR 0115. Keep, or back to 0115 with only its named exceptions? (ADR 0226)
- Q4. "I liked buttons highlights": read as the brass edge round a framed button under the pointer, now the hover of every button, column head and row, with brass words. The right one, or another (the pressed bronze edge, the primary's standing edge)? (ADR 0227)
- Q5. The character list's columns: Name | Class and level | Race | Last on | Status (in the game / wait N min / retired), Where, Rent and Profile at the right. Is "Retired" the right word for MUME's delete column, and should retired characters sort last and dim? (ADR 0227)
- Q6. The loading bar in play: the same one line, 560 wide over the action block, gone 4 s after ready. Keep, or show nothing in play unless it takes over 10 s? (ADR 0227)

## Handoff / resume

Updated: 2026-12-03
Commit: feat/ux-a-foundations
Implemented: see Acceptance.
Validation: tools/quick_gate.sh on the branch.
Next action: slices B-F migrate their callers; lower the ceilings in tests/hud_style_ratchet.json as they land.
Blockers / unverified: no picture taken (packages ran); the UI scale and the hover look are unseen on a screen.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all: UI scale, the one highlight, naming tooltips, list rows and size classes are not shown on a screen
Missing view: not a room picture: HUD/window captures at two UI scales, a hovered list row (the one highlight), an open tooltip, and a window at a small and a large size class
