---
id: "FEAT.43"
kind: "feature"
status: "done"
priority: "P1"
area: "hud/log"
legacy_id: "FEAT.43"
owner: "unassigned"
closed: "2026-10-25"
---

# FEAT.43 — Highlights that draw focus: a Highlight Line rule with stronger effects and colours
## Goal and scope

The user, 2026-10-15, reviewing their Powwow warrior setup (`/home/db/mume/powwow`, `m` and `pow/`) for mume3d. Their starter aliases are in the Core profile files in the user folder (aliases.txt, vars.txt, bindings.txt, gags.txt).

Powwow highlighted many lines (tells, PANIC, linkless, condition words, bashes, poison, door names, departures
with a big direction, tracks). "Highlights are not as important, but we might want to add some focus to the
highlighted events! More effects, more colours, make sure we don't miss them." A Highlight Line rule beside the Gag
(same engine, FEAT.34), with effects that draw the eye, not only a colour.

## Acceptance

- Line rules can highlight a line or part of it with a colour and an attention effect.
- A starter set covers the events listed above.

## Validation

`tests/highlight_smoke.gd` (no map): the style syntax and its errors; the starter list valid in both engines, its
level-3 lines, door names, condition words and `linkless` as marked parts (a glued prompt shifts the part); the Log's
markup (colour, bold, MUME's colours kept outside the part, `hlpulse` and the faint ground at level 2+), a gagged line
not highlighted, Main untouched; the Log's menu ("Highlight this line…", Highlight groups, Reload of both files); the
editor in highlight mode writing `RULE => PART: STYLE` and the next line highlighted; the pulse's curve; the notice's
repeat count, cut and lifetime. Gate: quick_gate with highlight, gag_engine, gag_log, gag_editor, important_log,
log_* , console_lines and hud smokes.

## Decisions and evidence

- Closed 2026-10-25 by test: highlight_smoke (the style syntax, the starter list valid in both engines, the Log's markup and pulse, a hidden line not highlighted, the editor's highlight mode), fast tier passed on 9bbb62649.

- 2026-10-15, the coordinator's recommendation, to which the user said "continue" (recorded as the user's go-ahead):
  a Highlight is a new Line rule action beside the Gag, in the same client engine (src/session/gags/, native
  gag_index + GDScript twin) and syntax. Levels: 1 colour + bold in the Log (the part or the whole line); 2 plus a
  short pulse/glow of the Log line; 3 plus a brief notice near the player's top-left frame. No sound now. Level 3 only
  for tells, PANIC, someone bashing you, poison (venom/arachnia/psylonia). Muted Tolkien palette, restrained text, no
  new play tooltips; editable from the Log's right-click menu reusing the Gag editor.
- The implementer's choice (asked to choose and record why): **a file of its own, `highlights.txt`**, beside
  gags.txt, not a marker in gags.txt. A Gag drops a line and a Highlight shows it louder, so they never both apply to
  one line; their groups are switched apart in the Log's menu; gags.txt keeps the plain syntax `#gag` and the Gag editor
  write. HighlightList is a GagList (same parsing, groups, hit counts, reload, engine) with its own file, state file
  (`highlights-state.json`) and engine instance; the C++ engine needed no change (the part is a named group in the
  stored regex).
- Line syntax: `RULE [@ CONDITION] => [PART:] COLOUR [bold] [pulse|notice]` (HighlightRule). Colours keep MUME's (and
  Powwow's) names, drawn from a muted palette (moss, brick, ochre, slate, heather, sea-green, parchment, amber). The
  first rule in file order wins.
- Level 2's lasting cue: besides the glow (2.4 s, timed by the clock so a tab switch does not replay it) the line keeps
  a faint ground of its colour, so a line glowed while the eyes were elsewhere still stands out.
- GagRule's word keys (colour conditions, Highlight parts) now also stop at punctuation (`hurt.`, `(linkless)`), not
  only at blanks; a Gag condition naming a word before a full stop now finds it.
- The starter list (HighlightStarter) is from `/home/db/mume/powwow/m` (#mark), `pow/elestir.pow`, `pow/condition.pow`
  and `pow/doors.pow` (#action ... #print substitutions): tells, PANIC, bashes (on you: notice; others, dodges,
  recovery), poison (yours: notice; others'), lost link / reconnected / linkless, condition words, aura traces, corpses,
  "passes dangerously close to your hiding place", door names, paranoid, presence, blood, portal. It is a GDScript
  constant because the export takes only data/*.json.

## Handoff / resume

Updated: 2026-10-15 (Europe/Berlin)
Commit: branch `claude/highlights` (FEAT.43 3395286b6, merge of origin/main 7dccd43c0 5e9cd93e8, this record's commit)
Implemented: `HighlightRule` (the `=> [PART:] STYLE` syntax, the muted palette), `HighlightList` (a GagList on
`user://highlights.txt` + `highlights-state.json`, its own engine instance, `highlight(entry)` -> style and the part's
place, `highlighted` signal), `HighlightStarter` (the starter list from the Powwow files), `HighlightStyle` (the Log
line's BBCode: part or whole line in colour/bold, MUME's colours kept elsewhere; level 2+ `hlpulse` + faint ground),
`HighlightPulse` (the RichTextEffect, installed on the Log's label), `HighlightNotice` (HUD, right of the player's
frame, level 3). `GagRule.compile(text, mark)` makes the part a named group; word keys stop at punctuation.
`GagList` takes a file/state name and a `compile_line()` hook. ImportantLog.highlight, ConsolePanel.write_highlighted,
LogMenu ("Highlight this line…", Highlight groups, Reload both), GagEditor highlight mode, SessionController
setup_highlights().
Validation: `tests/highlight_smoke.gd` ok (93 checks). Gate at 5e9cd93e8 (merged tree): `tools/quick_gate.sh
highlight_smoke gag_engine_smoke gag_log_smoke gag_editor_smoke important_log_smoke log_hookup_smoke log_off_smoke
log_rent_smoke log_rule_editor_smoke console_lines_smoke hud_smoke hud_top_band_smoke hud_resize_smoke`: 15 of 16
passed, scripts_compile and architecture green; **console_lines_smoke failed on LEAK 10>0** (logs
/tmp/mume3d-gate-268831). Run again with --verbose and the map: the objects alive at exit are
src/runtime/hud/input_profile.gd, command_engine.gd, key_combos.gd, src/runtime/app/command_runner.gd and RefCounteds, from FEAT.45/46
(landed on main just before this merge), none of this branch's; to be confirmed on main by the verifier.
Next action: land; check console_lines_smoke on main (the input layer's leak).
Blockers / unverified: nothing seen in a window (the Log's colours, the glow, the notice's place and look); no live
session: MMapper ranks lines before the client sees them, so a starter line MMapper ranks 0 (perhaps door or aura
lines) never reaches the Log to be highlighted; Highlights apply in the Log only, not in Main while MMapper sends no
Log. No `#highlight` command yet.
Proposed TODO / changelog text: FEAT.43 Highlights: a Line rule beside the Gag in `highlights.txt` (`RULE => [PART:]
COLOUR [bold] [pulse|notice]`): colour and bold in the Log, a short glow on a faint ground, and for tells, PANIC, a
bash on you and poison a notice beside the player's frame. A starter list from the user's Powwow marks; "Highlight this
line…" on the Log's menu. Remaining: a look in a window and a live session.
