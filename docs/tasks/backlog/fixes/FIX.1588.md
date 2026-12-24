---
id: "FIX.1588"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "hooks_rest_smoke passes, and views of 14409 and 14410 are drawn without giving up"}
topic_plan: "self"
fast_check: "tests/hooks_rest_smoke.gd"
deep_check: "capture of rooms 14409 and 14410 on the rented machine"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "indemma-fixer a37f0404ee684174d"]
landed: "ac88326daec5 2026-12-24"
landed_work: "63707a504139"
review: {"reviewer": "indemma-reviewer aa7c8663a0de94ab0", "day": "2026-12-23", "sha": "a30d85e41f13", "verdict": "land", "check": ["hooks_rest_smoke"], "source": "<storage>/topics/feat-633/review-43/claude-1221/review-1588.md, a fresh agent started by the session House kit, which did not write the code", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "landed": "ac88326daec5 2026-12-24"}
stage: "live"
stage_note: "Missing to close: a review of what landed (1 commit(s) with changes after the judged a30d85e41f13) \u00b7 planned: scenario \u00b7 hooks_rest_smoke passes, and views of 14409 and 14410 are drawn without giving up"
---

# FIX.1588 — The game never finishes drawing the remains of an inn: 14409 and 14410 stay busy for ever
## Goal and scope

Request: the space of 14409 and 14410 comes to rest, by a cure in the hook and not by a time limit, with a rule test that
every hook rests in every kind of space (found 2026-12-23, below).
Outcome: a window hook is at work only while it has work it can do in the place drawn.

## Acceptance

- Views of 14409 and 14410 are drawn; the capture does not give up waiting for rooms_ready.
- Every window hook comes to rest in a place that has nothing for it (tests/hooks_rest_smoke.gd).
- A capture that gives up names the hooks still at work.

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

## Found 2026-12-23

Order of 44 pictures for FEAT.633: views in14409 and in14410 failed twice on the laptop and once on the rented machine, main 9622e3a4d8, baked world a7fb8319e3. The land is done; hooks_building() (src/runtime/world/map_window.gd:944) stays true, so one WindowHook never stops building. Which one is not traced. Outcome: the space comes to rest, by a cure in the hook and not by a time limit; a rule test that every hook rests in every kind of space.

## Pictures 2026-12-23

Both rooms draw now (branch fix/inn-busy-1223). Left for another ticket: 14409 and 14410 show the same view though one is the storey above the other, so the upper room seems not drawn as its own.

## Independent review 2026-12-23 · a30d85e41f13 · indemma-reviewer aa7c8663a0de94ab0

- reviewer: indemma-reviewer aa7c8663a0de94ab0
- day: 2026-12-23
- sha: a30d85e41f13
- verdict: land
- check: hooks_rest_smoke
- source: <storage>/topics/feat-633/review-43/claude-1221/review-1588.md, a fresh agent started by the session House kit, which did not write the code
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a
