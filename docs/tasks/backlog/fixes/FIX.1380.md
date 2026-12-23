---
id: "FIX.1380"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Each listed command does what its help says; no # line reaches MUME"}
topic_plan: "self"
fast_check: "tests/command_engine_smoke.gd and tests/client_verbs_smoke.gd"
deep_check: "quick_gate; a live session typing the listed lines"
landed: "89e996d09242 2026-12-22"
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client", "mume-19"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["command_engine_smoke", "client_verbs_smoke"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "89e996d09242 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1380 — Client language: commands and rules that did other than written (review 2026-12-21)
## Goal and scope

The user, 2026-12-21: "Review the built in client, integration with the godot engine, language sanity and completeness.
Make sure there are no bugs - test all commands, test engine, propose improvements and extensions."

Found by reading the engine and by running every registered command:

1. `#gag +label` / `-label` made a new Gag of that text instead of switching the one labelled so.
2. `#level -x` (`#mark`, `#reaction`, `#action`) could switch a rule of another kind with that label.
3. A rule with no label, switched off, was on again after a reload: the file could not say it. Now `>-`.
4. `#unbind KEY` said "unbound" while the character's own binding still answered.
5. A line starting with `#` that is no command (`#5 north`, a typed `# note`) was sent to MUME.
6. A colour code split between two chunks of output hid the line from the actions.
7. Actions fired out of the game (login, account menu), against ADR 0213 and the manual.
8. A body in double braces or with spaces at its edge changed when its file was written back.
9. MUME's text filled into `#quick LABEL=COMMAND` was read as commands at the click: a tell holding `;drop all` put that
   behind the player's button.
10. `#way WORD` with a word it does not know opened the current door; `#edit WORD` said nothing.
11. `#calls` was on no page of `#help`; `#help COMMAND` was unknown.
12. The AI import's rule detection missed `#level`, `#mark` and `#reaction`; the manual and the conversion prompt called
    them unbuilt, and the manual named a wrong key for `#slot 1`.

## Acceptance

- Each of 1 to 11 does what its help and the manual say.
- Every registered command is on `#help`'s page and in the manual's list, runs with no argument and with a wrong one
  without a script error, sends no `#` line to MUME, and sends nothing for a word it does not know.

## Validation

`tests/command_engine_smoke.gd`, `tests/client_actions_smoke.gd`, `tests/client_verbs_smoke.gd` (`command_checks()` walks
the registry), `tests/client_manual_smoke.gd`; quick_gate.

## Decisions and evidence

ADR 0302 (the language), ADR 0213 (actions only while playing).

## Handoff / resume

Updated: 2026-12-21 CET
Next action: land feat/client-script-1221 with FEAT.580
Blockers / unverified: not played on a live character

## Independent review 2026-12-21

Added by the review: a value in #aim was read as commands too; a layer option matched a prefix (#gag -charm made a character gag on m); a line that became a # line after its variables were filled in was sent; #export could write over a script; #var -core could write a value that reads back as rules. All fixed on the branch with tests. command_engine_smoke fails 29 checks on main's sources.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: command_engine_smoke, client_verbs_smoke
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
