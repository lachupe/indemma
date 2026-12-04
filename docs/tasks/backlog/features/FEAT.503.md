---
id: "FEAT.503"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.503 — Character info page: current stats in MUME's own format, a bit bigger; the rest in one fold-out (train status, TPs, citizenships, weight); keep the focus with name and age
## Goal and scope

The user, 2026-12-04, on the character info page (the sheet; src/runtime/hud/character_sheet_window.gd and its pages),
verbatim:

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

Then: "So double check the info panel. May be optimize the sections a bit more and the visuals. It is a good
improvement". So the slice starts with a review of today's page (development captures of each section, serial, one
Godot, 8 GB free, never during a package; the code of each section): what each section shows, what repeats, what is
rarely read; then the sections are tightened and the visuals improved in the same slice, the user's points below kept.

So:
- Keep the head as it is: the focus above the character, name and age.
- Current stats first, in MUME's own format (the lines as `info`/`stat`/`score` print them, which old players know),
  a bit bigger so they stand out.
- Alignment shown prominently with the stats.
- One fold-out below the stats ("show more") opens everything else at once: no table of all the extras, no three
  buttons.
- What players check most goes where it is seen without hunting: travel points (TPs), citizenships, weight
  (carried / can carry), alignment, and the train status (sessions left to practise/train). Train status loads on a
  click (sends MUME's command quietly through the one sender) or loads with the fold-out.

Fact and owner: the sheet's sections: CharacterSheetWindow (show_sheet) over CharSheet (session/char_sheet.gd), which
keeps MUME's replies (stat, info, score); MUME's text arrives through MMapper.Char.* packages. Look up with
`tools/facts.py who`.

## Acceptance

- The stats block reads as MUME prints it, larger than the rest; alignment, TPs, citizenships and weight are visible
  without opening anything (or first in the fold-out, if the user prefers on the look).
- Everything else is behind one fold-out; no extra buttons.
- Train status is one click (or loads with the fold-out) and shows MUME's answer.
- The head (focus, name, age) is unchanged.

## Validation

character_sheet_smoke (rules: the stats lines are MUME's words in order, the fold-out holds the rest, no extra
buttons); the user's look.

## Handoff / resume

Updated: 2026-12-04 CET

Slice 1 (branch feat/char-info-503): built. The head keeps portrait, name, level, title and now the age; the stats are
MUME's three lines (`Str:.. Int:..`, `OB: ..%, DB: ..%, PB: ..%, Armour: ..%. Wimpy: .. Mood: ..`, `Needed: .. xp, ..
tp. Gold: .. Alert: ..`) in the terminal face a step larger, the alignment's sentence bold under them; beside them
travel points, citizenships (welcome in), the load (MUME's pounds and word; MUME states no "can carry" figure) and the
practice sessions left, whose one click asks `prac` quietly through KnownSkills.request(). Tiles, the ability-set
table and its three buttons are gone; progress, effects and wounds, person, languages and skills sit in one fold-out.
ADR 0246. Review: <storage>/fix503/REVIEW.md. Pictures for the look: queued with the Coordinator
(<storage>/fix503/VIEWS.md); the hud_capture --sheet run on the test machine never got past the map load (420 s).
