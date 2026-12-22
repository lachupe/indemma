---
id: "FIX.214"
kind: "fix"
status: "done"
priority: "P1"
area: "hud/presentation"
legacy_id: "FIX.214"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.214 — Stats corner: OB/DB/PB column, colours, rule; wimpy dragged on the hero's bar
## Goal and scope

The user, 2026-10-15, before play-testing on the real game (decisions given through the coordinator; not to be
reopened). The lower-right stats corner:

1. OB / DB / PB: names in a column at each cell's left, numbers right-aligned at its right, the row ending flush with
   the modes' row below (no stray right padding). Each name in its own fixed muted hue (muted Tolkien palette, no
   bright cartoon colours); a number that rises or falls is briefly tinted muted green or red.
2. Wimpy off this row entirely. It lives on the avatar (the player's top-left unit frame) as the line already drawn on
   the hit-point bar. The line is draggable: while dragging it shows the number; on release `change wimpy N` goes to
   MUME; the line then follows what MUME confirms. No extra key.
3. Mood, spellcasting and alertness stay where they are; a thin rule (or small gap) between the stats row and the
   modes row so they no longer read as one block.
4. Leave room in the corner for alias buttons later (a user-editable alias panel is a future feature); not built.

Owned paths: `src/runtime/hud/stats_bar.gd`, `src/runtime/hud/hud.gd` (lower-right layout), `src/runtime/hud/vital_bar.gd`,
`src/runtime/hud/unit_frame.gd`, `src/runtime/hud/mode_badges.gd` (`ask_wimpy()`), and their smokes.

## Acceptance

- OB/DB/PB: each cell reads its name at the left (in NAME_HUES, distinct, muted) and its number right-aligned; the
  PB number ends where the modes' words below end; no Wimpy cell or dot on the row.
- A number that changed is tinted (rise green, fall red, both muted) and fades back to the text colour in ~2 s; the
  first value after "—" is not tinted.
- A 1 px rule (`Hud.stats_rule`) stands between the figures and the modes, a gutter either side.
- On the hero's hit-point bar the wimpy line can be grabbed (within 6 px; at the bar's left end for wimpy 0) once
  MUME has said the wimpy and the full hit points; while held the bar reads `wimpy N`; let go, `change wimpy N`
  goes once (asked of the action model like the old wimpy pill, `ModeBadges.ask_wimpy()`); the line keeps MUME's
  value with the asked one faint beside it until MUME's answer (MMapper.Char.Wimpy/.Stat/.Score) moves it or 5 s
  pass. No tooltip added.
- The corner layout keeps an alias row possible above the figures (comment at `Hud.stats_rule`); nothing built.

## Validation

`./run.sh --headless --script tests/status_line_smoke.gd` (new checks: figure layout/hues/flush end, rise/fall tint
and fade, rule placement, wimpy drag → `change wimpy 35` → line follows MUME), `bottom_bars_smoke`,
`key_hints_smoke`, `hud_lower_right_smoke`, `effects_strip_smoke`; then `tools/quick_gate.sh` with them.

## Decisions and evidence

- Interpretation of "names in a column": one row (the user also says "the row ending flush"), each cell's name fixed
  at its left and its number right-aligned at its right, so names stand at the same place whatever the numbers are.
  If the user meant a three-line stacked table, only `StatsBar.use_compact()` and `Hud.layout()` change.
- The stray right padding came from the Wimpy label: right-aligned with no margin and its room kept empty while MUME
  had not said it. Removing it lets the PB number end where the modes' words end (both inset by STATUS_PAD).
- Hues: OB a dull rust, DB a slate blue, PB a pale ochre (saturation ≤ 0.42); rise `#97B875`-ish moss, fall a dull
  brick. Chosen to sit with the palette's brick/slate/moss pools and parchment text.
- The wimpy drag goes through `ModeBadges.ask_wimpy()` so the action model can refuse it and the badges' wait
  (`wimpy_serial`) applies, as for the old pill click.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: see branch `claude/hud-stats-room-card` (worktree `/home/db/mume/mume3d-hud-stats`)
Implemented: all four points above.
Validation: status_line_smoke 95, bottom_bars_smoke 99, key_hints_smoke 39, hud_lower_right_smoke 22,
effects_strip_smoke 90 — green alone; the quick gate over all the branch's touched smokes green (see FEAT.27's
handoff: first run 17/18 with a door_state_smoke expectation fixed, rerun PASSED).
Next action: the user looks at the corner and drags the wimpy line in the real game.
Blockers / unverified: on screen (hues, tint feel, rule); the drag against real MUME. MMapper parses
"Wimpy set to: N" and sends MMapper.Char.Wimpy (src/parser/CharLines.cpp, FrontendMessages.h), so the line should
move on MUME's answer; CharVitals' header comment ("MMapper does not send it yet", 2026-10-01) is stale.
Proposed TODO / changelog text: Stats corner: OB/DB/PB names stand in a column in their own muted hues with the
numbers right-aligned and flush with the modes below, a changed number tinted green/red for a moment; a thin rule
parts the figures from the modes; Wimpy left the row — drag the wimpy line on your hit-point bar to set it
(`change wimpy N`, the line follows MUME's answer). Unverified: on screen and against live MUME.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
