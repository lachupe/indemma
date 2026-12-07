---
id: "FEAT.479"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "ce9091487bab 2026-12-04"
stage: "shots"
branch: "feat/stat-peek-479"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.479 — Stat peek: a held button sends stat and turns the lower-right corner into MUME's stat text with our effect icons

## Goal and scope

The user, 2026-12-03 (exact words):
"One more smart idea:

the right lower corner panel should repeat behaviour of the room info panel

we need a button to press (stat button), which sends stat command, receives, parses and then converts the right lower corner panel into almost mume output text panel

it prints the stat output, but augments it with our icons for the effects on the left side of each effect.

Another wish. Send the command and trigger everything on button press, hide the panel on button release or a few seconds after showing it. whatever comes first, but at least X seconds (i think 3 is good)"

A Stat button (and a key, through FEAT.478's press/release binding): on press it sends `stat`, reads MUME's answer (the
character sheet's reader already parses it: one owner, no second parser) and turns the lower-right corner (StatusCorner,
from the UI package) into a panel of MUME's stat text, like the room info panel shows MUME's room text, with our effect icon
left of each effect line (the same icons the effects row uses, CharAffects). On release, or after a few seconds, the
corner goes back, whichever comes first, but it stays at least 3 s ("i think 3 is good").

## Acceptance

- Press: `stat` sent once; the corner shows the answer within a frame of it arriving, each effect line with its icon.
- Release before 3 s: it stays until 3 s; held longer: it hides on release; never held: it hides after the timeout.
- The corner's own rows come back as they were.

## Validation

A smoke feeding a recorded stat answer: lines, icons, the 3 s floor, release.

## Answer 2026-12-03 (Fable's plan, `<storage>/fable-1203-review/PLAN.md`)

Fable proposed Keypad Plus held. The user: "I had keypad enter for that". Decided: Keypad Enter held is the stat
peek (also while typing); the main Enter sends the command line; the on-screen Stat button stays; rebindable.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch feat/stat-peek-479
Implemented: StatPeek (src/runtime/hud/stat_peek.gd), a panel StatusCorner hosts in its region; Peeks' row `stat`
(show_after 0: shown at the press itself; min_show 3 s; max_show 8 s, the timeout; not spoiled by another key).
`#bind Keypad Enter=#peek stat` (was `#window line`; the main Enter still opens and sends the line); a pad key, so it acts
while typing. The screen's Stat button is the figures (OB · DB · PB) held (Peeks.watch_button()); a typed `#peek stat`
(no key) shows until the timeout. The text is the character sheet's (MMapper.Char.Stat `text`, `affects` through
CharSheet; no parser here); an effect line (`- NAME`, NAME one of the reply's `affects`) carries the effects column's
icon (EffectsStrip.icon_cell(), the same dress() as the column). One sender of `stat`: StatsBar.ask_stat(), quiet
(QuietRead, by the player, no Log line) where MMapper has the quiet command, typed otherwise; the figures' click,
`#stat` (Ctrl+P) and the peek all use it. The corner's rows sit in one holder (`StatusCorner.rows`) hidden while the
panel shows; their layout is untouched, so they come back where they stood.
Validation: tests/stat_peek_smoke.gd (lines, icons, the 3 s floor, release, the timeout, the button, the rows' rects
restored); peeks_smoke covers the row through its registry loop.
Next action: the user's look (Keypad Enter in play; the panel's width wraps MUME's long first line at the corner's width).
Blockers / unverified: not seen live; a quiet `stat` hides the figures' click answer from the Transcript too (one sender).

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all: the lower-right corner turned into MUME's stat text with effect icons is not shown
Missing view: not a room picture: HUD capture of the lower-right corner while the Stat button / Keypad Enter is held, showing the stat text with effect icons left of each effect line, and the corner back after release (min 3 s)
