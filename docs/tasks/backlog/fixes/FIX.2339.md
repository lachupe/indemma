---
id: "FIX.2339"
kind: "fix"
status: "parked"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2339 — Many single background jobs that each wait for a model read could stop the game
## Goal and scope

Request: found 2026-12-29 by the worker and the review (163) of FIX.2257, by reading; never seen in play.
Outcome: single add_task jobs that each need an uncached model cannot fill the pool while all of them wait for a read thread (KitLoad._load_here, src/runtime/render/kit_load.gd).
Depends on: FIX.2257 (cures the same hang for group tasks)
Constraints: reading in place in a single job brings the leftover object of FIX.2175 and FIX.2203 back, so that is not the cure. Client only, no bake.

## Acceptance

- As many single jobs as the pool has threads, each reading an uncached model, all end.
- No "Leaked instance" line at exit.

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

30 Dec: the hang is real in the loader (kit_load.gd:383, probe: 2 of 6 hung), but by reading no single job of the game loads an uncached model; both callers are preloaded on main. No player can meet it today: parked, no code.
