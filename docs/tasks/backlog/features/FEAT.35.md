---
id: "FEAT.35"
kind: "feature"
status: "done"
priority: "P1"
area: "hud/log"
legacy_id: "FEAT.35"
owner: "unassigned"
closed: "2026-10-25"
---

# FEAT.35 — Gag editor: click a Log line to make a Gag (spans, placeholders, alternatives, colour)
## Goal and scope

The user, 2026-10-15 (grilling session). Click a Log line to make a Gag ([spec](../../play-readiness/spec.md), Gags section, Editor): drag a span
to `*`, click a word to cycle literal/`%w`/`%d`/`*`, Alt-click for `{...}` alternatives, offer a coloured
word's colour as a condition, default action ignore; saves to `gags.txt` through FEAT.34. Extends or
replaces `src/runtime/hud/log_rule_editor.gd` for Gags. Depends on FEAT.34.

## Acceptance

- From a clicked line the user can make each of: exact, a span as `*` (across words and inside a word), a word as `%w`/`%d`, alternatives, a colour condition.
- A preview shows the rule text and whether it matches the clicked line before saving.
- The saved rule gags the next matching line at once.

## Validation

Editor smoke driving the clicks; `tools/quick_gate.sh` with it and FEAT.34's smokes.

## Decisions and evidence

- Closed 2026-10-25 by test: gag_editor_smoke (word, span, alternatives and colour rules made by the editor's clicks; preview of the match; Save hides the next matching line), fast tier passed on 9bbb62649.

See the spec and ADR 0001; terms in CONTEXT.md.

## Choices made in implementation

- "Click a Log line" is the Log's right-click menu (LogMenu, FEAT.34) item "Gag this line…"; a left click keeps
  selecting text for copying.
- The editor is a new `src/runtime/hud/gag_editor.gd` beside `log_rule_editor.gd`, which stays for MMapper's ranking ("Rank this
  line in MMapper…").
- The drag is over a read-only copy of the line in the editor: the selection on mouse release becomes a `*` span
  (several spans allowed, "Clear spans" undoes them); words a span covers go back to literal.
- A coloured word's condition is keyed `$n` when the word is a placeholder, else by the word itself (offered only for
  the first occurrence of that word and words without `,` `=` or a leading `$`).
- A group can be named in the editor (default none).

## Handoff / resume

Updated: 2026-10-15 (Europe/Berlin)
Commit: branch `claude/gags` (this record's commit, after FEAT.34's)
Implemented: `GagEditor` (src/runtime/hud/gag_editor.gd): opened on a line (glued prompt taken off), word buttons cycle
literal -> `%w` -> `%d` (numbers only) -> `*`, Alt-click makes a `{...}` choice with a field for the alternatives,
drag over the line's text makes a span `*` (across words or inside a word), a bold/coloured word offers its
attributes as a condition, action ignore, optional group; the preview shows the rule text and whether it matches the
clicked line (colours included); Save writes gags.txt through GagList.add_rule() and the next matching line is gagged.
Wired in SessionController.setup_gags() (popup, the menu's "Gag this line…", a notice on save).
Validation: `tests/gag_editor_smoke.gd` ok (25 checks), driving the buttons' pressed/gui_input and the span field's
selection; Gate: `tools/quick_gate.sh --base=origin/main` with line_assembly, gag_engine, gag_log, gag_editor, important_log, log_rule_editor, log_hookup and session smokes PASSED at 6b566ac4a (13 of 13, logs /tmp/mume3d-gate-977565).
Next action: land with FIX.215 and FEAT.34; the user tries it in a session.
Blockers / unverified: not seen in a window (no window opened): layout, sizes, the real mouse drag in the read-only
field.
Proposed TODO / changelog text: FEAT.35 -- Gag editor: the Log's right-click "Gag this line…" opens an editor that
turns the line into a Gag by clicks (word -> %w/%d/*, Alt-click alternatives, drag a span to *, a bold or coloured word
as a condition), previews whether it matches and saves it to gags.txt, gagging the next such line at once.
