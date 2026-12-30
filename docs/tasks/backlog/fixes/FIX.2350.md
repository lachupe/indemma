---
id: "FIX.2350"
kind: "fix"
status: "superseded"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
closed: "2026-12-30"
superseded_by: "FIX.2349"
---

# FIX.2350 — Things hung from a cave-shell ceiling are measured against a ceiling the player does not see
## Goal and scope

Request: found while curing FIX.2338, measured 2026-12-29 (storage/topics/bugfixing-1224b/2338-findings.md); not reported by a player.
Outcome: lamps, columns and chimneys in rooms drawn by the baked cave shell meet the rock of the shell.
Depends on: FIX.2338
Constraints: these rooms hide their own ceiling; the baked shell is what is seen. hung_on_rock.gd seats some hung meshes on the shell again: look first at what still uses height_over() there.

## Acceptance

- Pictures of 109555 and 111213 show whether a lamp or column ends in the air or in the rock; without a visible fault the ticket is closed.
- Told minus shell, median, with FIX.2338 / before it: 105602 -0.16 / -0.51, 109555 +0.74 / +0.39, 110037 +0.23 / -0.56, 111213 +0.41 / -0.43.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Decisions and evidence

29 Dec, pictures before and after FIX.2338 (storage/topics/bugfixing-1224b/2338-columns.png, 2338-lamps.png): the column of 105602 ended short of the ceiling and now reaches it; the lamp of 110037 hangs the same in both; the views of 109555 show no lamp and no change. 111213 was not pictured.

## Decisions and evidence

29 Dec, review 170: with FIX.2338 the height told in 109555 is 0.74 m above the shell (0.39 before), so a hung lamp there could sit in the rock; none was found in the sample. First step: count the rough-cut rooms the cave shell draws and the hung things in them.

## Decisions and evidence

30 Dec, Bugfixing on pictures of main (run main-1230-003054-423617): 111213 north and 109555 north show no lamp, column or chimney ending in the air or in the rock. By this ticket's own acceptance: closed.

## Superseded 2026-12-30 by FIX.2349

FIX.2349 measures things against the drawn rock ceiling; pictures of 111213 and 109555 show nothing ending in the air
