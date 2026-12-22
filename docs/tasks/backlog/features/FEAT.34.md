---
id: "FEAT.34"
kind: "feature"
status: "done"
priority: "P1"
area: "hud/log"
legacy_id: "FEAT.34"
owner: "unassigned"
closed: "2026-10-25"
---

# FEAT.34 — Gag engine: client-side C++ Line rule matcher, gags.txt, groups, hit counts, reload
## Goal and scope

The user, 2026-10-15 (grilling session). A client-side Gag engine (ADR 0001, [spec](../../play-readiness/spec.md), Gags section): C++ GDExtension
in `native/` with a GDScript twin, `gags.txt` (client-wide), groups on/off, hit counts, reload on file
change and from the menu, `#gag`/`#ungag`/`#reload`. Gags apply on top of MMapper's Log; the Transcript
keeps every line. Depends on FIX.215.

## Acceptance

- Rules from the spec's syntax (`*`, `%w`, `%d`, `{a|b}`, `re:`, colour condition) compile to one regex each; exact lines hit a hash set.
- C++ and GDScript engines give identical results on a shared fixture of rules and lines (thousands of rules).
- A new or edited rule applies to the next line without restart; lines already shown stay.
- Groups switch on/off; hit counts kept per rule.
- Matching 5000 rules over a captured session stays well under 1 ms per line (measured, number recorded).

## Validation

Engine smoke (C++ vs GDScript parity + timing); Log smoke for gagged lines; `tools/quick_gate.sh` with them.

## Decisions and evidence

- Closed 2026-10-25 by test: gag_engine_smoke and gag_log_smoke (C++ and GDScript engines agree on 5000 fixture rules and all session lines; a new rule hides the next line at once; groups and hit counts; the measured per-line time is recorded in the handoff), fast tier passed on 9bbb62649.

See the spec and ADR 0001; terms in CONTEXT.md.

## Choices made in implementation (closest to the spec; not reopened)

- Colour condition syntax in gags.txt: a trailing ` @ ` then `key=attr[+attr]`, comma-separated: `$1`, `$2`... name the
  placeholders in order, a plain key names a word of the rule (first whole-word occurrence) or, in `re:`, a named
  group. Attributes: `bold`, `black` ... `white`. A tail that does not read as a condition stays rule text.
- `\x` escapes a syntax character (`\*`, `\%`, `\{`); `re:` rules are anchored at the line's start unless they begin
  with `^`.
- Among several matching rules the earliest in the file wins (hit count goes to it).
- Line text for matching: `LineStart.clean()` (FIX.215) -- blanks at both ends and glued prompts off.
- Group on/off and hit counts are kept in `user://gags-state.json`, not in gags.txt (the file stays the user's). The
  "rule list" with hit counts is `#gag` (numbered, by group) and the Log's menu (per group: rules, hits).
- "The Log's menu" is a right-click menu on the Log (LogMenu); it replaces the right click that opened MMapper's rule
  editor directly ("Rank this line in MMapper..." is now an item of it).
- Gags apply to MMapper's Log only (ImportantLog). Without MMapper's Log (an older MMapper) the compact view shows
  Main, and no Gag applies there.
- Colour-conditioned rules are tried in GDScript (GagList), outside the engine, in the same id order; they need the
  line's ANSI text, which the engine's surface does not carry.

## Handoff / resume

Updated: 2026-10-15 (Europe/Berlin)
Commit: branch `claude/gags` (this record's commit, after FIX.215's)
Implemented: `NativeGagIndex` (native/gags/, libgag_index.so committed, `tools/build_native.sh --only=gag_index`) and
its GDScript twin `GagIndex` (src/runtime/session/gags/gag_index.gd): add/remove/match, every rule one regex string, exact
lines in a hash set, rules bucketed by their first whole literal word, the rest tried on every line, all on Godot's
RegEx. `GagRule` compiles the spec's syntax; `GagList` reads `user://gags.txt` (written with a commented header when
missing), groups, hit counts, reload on file change (polled once a second) and from the menu; `GagCommands` has
`#gag` (list / add), `#ungag RULE|N`, `#reload` in one file for 9.7's dispatcher (wired in
SessionController.run_line); `ImportantLog.gag` keeps gagged lines out of the Log (the Transcript is untouched);
`LogMenu` on the Log's right click: groups on/off, Reload Gags, Open rules folder, MMapper's rule editor.
Validation: `tests/gag_engine_smoke.gd` ok (49 checks): both analyse() agree on 5000 fixture rules (1814 exact, 2952
by word, 234 general); both engines give the same rule for all 3000 session lines and after removals; equal to
first-in-order brute force on a 200-line sample. **Measured with 5000 rules** (ThinkPad T14, other sessions' gates
running): C++ 10.5-20.2 us a line over the captured session, 60.4 us where no rule matches (GDScript 16-23 us and 98 us).
`tests/gag_log_smoke.gd` ok (53 checks). Gate: `tools/quick_gate.sh --base=origin/main` with line_assembly, gag_engine, gag_log, gag_editor, important_log, log_rule_editor, log_hookup and session smokes PASSED at 6b566ac4a (13 of 13, logs /tmp/mume3d-gate-977565).
Next action: land with FIX.215 and FEAT.35.
Blockers / unverified: no live session; the Log's menu and "Open rules folder" were not seen in a window (no window
opened); the web export uses the GDScript engine (not run there).
Proposed TODO / changelog text: FEAT.34 -- Gags: a client-side Gag engine (C++ GDExtension with a GDScript twin) over
MMapper's Log, from one client-wide `gags.txt` (`*`, `%w`, `%d`, `{a|b}`, `re:`, colour conditions, `[group]`s), with
groups switched in the Log's right-click menu, hit counts, reload on file change, and `#gag`/`#ungag`/`#reload`;
5000 rules cost about 10-60 us a line. The Transcript keeps every line.
