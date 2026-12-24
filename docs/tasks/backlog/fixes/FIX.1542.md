---
id: "FIX.1542"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "quit with pool work left ends the process every time"}
topic_plan: "self"
fast_check: "smokes compile_wait and small_town quit cases"
deep_check: "landing gate"
landed: "adf8ef3f922f 2026-12-24"
landed_work: "a50a95ef5a88"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "Sonnet worker of the Bugfixing session", "worker FIX.1542"]
review: {"reviewer": "fresh reviewer of batch 6", "model": "opus", "day": "2026-12-24", "sha": "a50a95ef5a88", "verdict": "land", "check": ["quit_pool_smoke"], "source": "<storage>/topics/bugfixing-1223/review-b6-small.md, second round, judged 3809ca8b4d; since then one test line, quit() to end_test(), read by the Bugfixing session, not by the reviewer", "landed": "adf8ef3f922f 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1542 — The game can hang at quit on work left in the pool: CompileWait markers and an unfinished small town plan
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: The game quits cleanly with CompileWait markers queued or a SmallTown plan unfinished.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Quitting with CompileWait markers queued ends without a hang.
- Quitting with a small town plan unfinished ends without a hang.
- No wait on the main thread while the game runs.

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

## Note 2026-12-22

Found by reading, 2026-12-22, beside village_lids' hang: a WorkerThreadPool task nobody collects is freed after GDScript has ended and the main thread waits for a lock that is gone. Same leftover on main: CompileWait markers queued at quit (56a24744b5); a SmallTown plan unfinished at quit (e837a2325d). The cure for house plans on feat/house-everywhere-1222: WindowRoofs.end_dropped(). Notes: storage/topics/feat-633/review-43/claude-1221/notes-lids-hang.md.

## Independent review 2026-12-24 · 3809ca8b4d00 · fresh reviewer of batch 6

- reviewer: fresh reviewer of batch 6
- model: opus
- day: 2026-12-24
- sha: 3809ca8b4d00
- verdict: land
- check: quit_pool_smoke
- source: <storage>/topics/bugfixing-1223/review-b6-small.md, second round
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

After the review's 3809ca8b4d only a50a95ef5a: quit_pool_smoke ends with end_test() instead of quit(), which had ended the shared test process (exit 134, 5 of 5 shared runs; now 0 of 5). No game code changed. No automatic check holds the Workers.end_all() call in MapExplorer._exit_tree; the probe showed 10 of 10 aborts without it, 0 of 10 with it.

## Independent review 2026-12-24 · a50a95ef5a88 · fresh reviewer of batch 6

- reviewer: fresh reviewer of batch 6
- model: opus
- day: 2026-12-24
- sha: a50a95ef5a88
- verdict: land
- check: quit_pool_smoke
- source: <storage>/topics/bugfixing-1223/review-b6-small.md, second round, judged 3809ca8b4d; since then one test line, quit() to end_test(), read by the Bugfixing session, not by the reviewer
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
