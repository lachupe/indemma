---
id: "BAKE.170"
kind: "bake"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["PERF.196"]
owner: "Bake"
verification: {"measurement": "step_contract.py --run on a full bake names no file and no kind that a Python step's row holds for nothing, or the step page says why; step 8 sleeps when only edges, sides or the file list changed"}
topic_plan: "self"
fast_check: "tests/test_step_folders.py, tests/test_bake_rules_page.py, tests/test_bake_recipe.py"
deep_check: "the next normal bake: same bytes"
stage: "in-progress"
branch: "perf/196-names-what-it-opens-1222"
worktree: "mume3d-bakeslow"
stage_note: "the runner notes what a step uses; the rows are cut after the 13:00 bake"
assignment: {"session": "2745cdd2-aab8-5221-8987-7075e448bfa1", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bakeslow", "branch": "perf/196-names-what-it-opens-1222", "started": "2026-12-22T03:53:54Z"}
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
review: {"reviewer": "Fresh reader of the four tickets, 2026-12-22", "day": "2026-12-22", "sha": "4beac1d5da", "verdict": "land", "check": ["test_step_folders.py"], "measured": "the note costs at most 0.3 s in a whole bake; step 8 opened 26 of 63 files it is woken by, before and after", "remaining": "no row is cut yet: the lists come from the next bake of the real map", "source": "<storage>/bake-review-1221/checks/review/REVIEW-FOUR.md", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1"}
---

# BAKE.170 — Bake steps are woken by files and pieces they never open: step 8 names 63 files and opens 26, so one door costs 84 seconds for nothing
## Goal and scope

Request: the user, 2026-12-21, on every bake step: "does bake support jamming the fan-out? [...] Code changes -> everyone after just says, OH all changed! and recalculated the whole bake." and
"So, can the step take a change detection protected (cheaply) input, only recalculate what is required."
On 2026-12-22 the user gave the bake to the Bake session: "Take over, decide what you do."
Outcome: the row of a step in `bake/recipe.py` names only the files and the kinds of pieces that the step uses. A change of anything else lets it sleep.
Measured on step 8 in the week to 2026-12-21: 63 files named, 26 opened, 15 kinds named, 3 read. One door that swings the other way cost 84 seconds and changed nothing; four such runs cost 331 seconds.
The same fault is known, uncounted, for 7, 7k, 8s, 8o, 8f and 8t.
Depends on: BAKE.169 (the portal shortcut), which takes the kinds that steps 7 and 8 name only for it.
Constraints: the release's results stay the same, byte for byte. Rules 2.1 and 4.2 of docs/contracts/bake-rules.md. ADR 0459.
Not in scope: reading only a part of a big file (BAKE.105), and what a script in Godot opens (no record there; by reading the script).

Fact and owner: none changes.

## Acceptance

- The runner notes for every step with a Python entry which files of `in/` it opened, which it only looked for, and which kinds it read; a command prints what the row names and a run did not use.
- For every such step the row names nothing that no full run uses, or the step's section of docs/current/bake-steps.md says why.
- Step 8 stays asleep when only the edge table, the sides or the list of files changed.
- No file of the world changes.

## Validation

Fast: tests/test_step_folders.py, tests/test_bake_rules_page.py, tests/test_bake_recipe.py. Deeper: the next normal bake. A file or a kind left out by mistake stops the step at once with its name;
a file that a step only looks for does not, so those are read in the code one by one.

## Decisions and evidence

- Decided by the Bake session on 2026-12-22 under the user's order above.
- `<storage>/bake-review-1221/steps/8.md`, sections 2, 6 and 13: the list of step 8 and what it cost.

## Handoff / resume

Updated: 2026-12-22 05:00 (Europe/Berlin)
Commit: the runner's note on `perf/196-names-what-it-opens-1222`, first commit; it rides in the 13:00 bake, so the 22:00 bake can cut with its lists
Implemented: the note and the command; no row is cut yet
Validation: tests/test_step_folders.py 125 OK
Next action: after the 13:00 bake `python3 -m bake.tools.step_contract --run=<kept bake>`, then cut the rows on the state with BAKE.169
Blockers / unverified: a run that took a kept result opens less than a full one; take the lists only from steps whose code had changed

## Independent review 2026-12-22 · 4beac1d5da · Fresh reader of the four tickets, 2026-12-22

- reviewer: Fresh reader of the four tickets, 2026-12-22
- day: 2026-12-22
- sha: 4beac1d5da
- verdict: land
- check: test_step_folders.py
- measured: the note costs at most 0.3 s in a whole bake; step 8 opened 26 of 63 files it is woken by, before and after
- remaining: no row is cut yet: the lists come from the next bake of the real map
- source: <storage>/bake-review-1221/checks/review/REVIEW-FOUR.md
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1
