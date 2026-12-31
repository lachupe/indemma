---
id: "BAKE.180"
kind: "bake"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.180 — landing_queue hold job ends before its child stops writing
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Cause and acceptance

Cause: tools/landing_queue.py:68-69 RECORDED: the TERM/INT/HUP trap kills the child ('kill $child') and runs job_end 143 and exit 143 at once, so the hold job's shell ends before its child has stopped writing. Fix: after the kill the trap waits for the child ('wait $child') before job_end. Acceptance: a test that starts a RECORDED job whose child writes a file in a loop, sends TERM, and finds no writes after the job's end is recorded (red on today's trap). Source: request of the Bake session 2026-12-23 (no report file).

## Closing reason 2026-12-31

On main: 22e1f903df, with a test.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
