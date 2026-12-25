---
id: "FEAT.503"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Reproduce the recorded probe on current main and see the stated outcome"}
topic_plan: "self"
fast_check: "the recorded probe or named smoke"
deep_check: "the recorded tour or picture check"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch feat/char-info-503 (record and ADR 0246) and records/char-info-1204 (a subset of this record: the section review, same as commit 5a1a7ab1) copied 2026-12-16; both branches deleted. This record and ADR 0246 were not on main; the 584-line window rewrite on the branch is not ported (main reworked the sheet on 2026-12-13, 7e2b5888ab "one-page character sheet", d76d10fc8a, 0fc5d52c02; character_sheet_window.gd now has 1107 lines).

Check of main's sheet against the user's quote above (read from the code, no picture taken):
- Met: head with name, level, title and age (bio line holds sex, age, height, weight); alignment card ("Alignment & Citizenship", the alignment sentence next to the citizenship words); TP line ("TP N · N to level"); weight (the Carried Weight section, and "Height .. · Weight .." in the copied text); no three buttons for ability sets (two small icon buttons: copy base stats, show stat details).
- Missing: (1) stats in MUME's own print format (the three lines `Str:.. Int:..`, `OB: ..%, DB: ..%, PB: ..%, Armour: ..%. Wimpy: .. Mood: ..`, `Needed: .. xp, .. tp. Gold: .. Alert: ..`); main shows OB/DB/PB/Armour as tiles and the abilities as a grid, in the sheet's own face; (2) train status / practice sessions left: no "prac" request or sessions figure in character_sheet_window.gd (main's session/known_skills.gd keeps `sessions_left` through take_sessions, so the figure exists, but the sheet window never shows it and has no click that asks `prac`; the branch had that click through KnownSkills.request() and the fact row `character.practice_sessions`); (3) "one fold-out below the stats that shows all the rest at once": main has a stat-details toggle for the ability-set table only, and the rest is one page, not behind a fold-out. The ability-set table the user called unnecessary ("no need to make a table of all the additionals") is still there, hidden until the toggle.
- Needs the user's look: whether the one-page sheet's tiles are acceptable in place of MUME's own lines ("Old players are very used"). If not, redo points 1 to 3 on the new window; the branch's window code does not rebase, but its text in ADR 0246 (the three lines and the practice-sessions fact) is the spec.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
