# 0246 — The character sheet shows the stats as MUME prints them; the rest in one fold-out
Status: accepted
Date: 2026-12-04   Decided by: the user
Tags: ui, hud, sheet   Tickets: FEAT.503

## The user's words
> I like the char info page refactoring, btw.
> I think a few remarks - The stats are important. Current stats. No need to make a table of all the additionals. and
> no need to add 3 buttons. May be add something like a un-collapsing below stats to show all the rest at once.
> Also train status is a very important thing. May incorporate this as a click on and load info. Or load it in the
> same collapsable.
> Stats shoud be shown in the same format as mume provides. Old players are very used. Just make it stand out a bit,
> make it a bit bigger.
> And keep the focus you had - above the char, name age.
> Players often check the info for: tps, citiyenshitps, weight!
> alignment is very important

## Context
The sheet of 2026-12-03 (FEAT.434) turned MUME's figures into tiles and a four-column table of ability sets with
three buttons; alignment and citizenships sat at the bottom of the Person part, the carried weight under the wounds,
and the practice sessions were not shown.

## Decision
- The head stays: portrait, name, level, class and race, title, age; the pools and the purse.
- The current stats are MUME's own lines, in its words and order, in the terminal's fixed-width face a step larger
  than the sheet's text: `Str:19 Int:18 Wis:16 Dex:13 Con:14 Wil:14 Per:12`, `OB: 93%, DB: 53%, PB: 93%, Armour: 77%.
  Wimpy: 315. Mood: wimpy.`, `Needed: 813,903 xp, 0 tp. Gold: 262. Alert: normal.`; the alignment's sentence under
  them, bold in the title's ink.
- Beside them, never folded away: travel points, where the character is welcome (citizenships), what it carries
  (MUME's pounds and its word for the load) and the practice sessions left. "Train status" is MUME's `prac` ("You have
  N practice sessions left."): one click asks it quietly through KnownSkills.request(), the one sender of `prac`.
- No table of the other ability sets and no buttons for them. Everything else (progress, effects and wounds, the
  person, languages and skills) stands behind one fold-out under the stats, opened at once.

## Why
Old players read MUME's lines at a glance; tiles and tables made them hunt. The facts players check most (the user:
"tps, citiyenshitps, weight!", "alignment is very important") must not need a click.

## Consequences
Refines FEAT.434's sheet layout (the lead block stays). MUME's "can carry" is not a figure MUME states; the load's word
stands for it. MMapper.Char.Abilities is still decoded and kept in CharSheet; the sheet no longer asks for it.

## Sources
FEAT.503; src/runtime/hud/character_sheet_window.gd; tests/character_sheet_smoke.gd.
