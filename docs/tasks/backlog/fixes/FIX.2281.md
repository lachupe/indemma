---
id: "FIX.2281"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "An effect that ends during a paged stat list stays ended"}
topic_plan: "self"
fast_check: "a library test red before"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2281 — An effect that ends while a long stat list waits at the pager can come back as active
## Goal and scope

Request: found 2026-12-29 by the worker and the review (151) of FIX.2120; no words of the user.
Outcome: an effect line that arrives while a stat or info list is paused at the pager is not undone when the list ends.
Depends on: FIX.2120 (indemma-libs)
Constraints: indemma-libs only; the pager guard is older than FIX.2120 and on main too

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- An effect line inside the pause marks the open list partial, for stat (effects) and info (wounds, bleeding).
- One pager test each for stat and info, red before.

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

29 Dec: independent reviews 162, 164 and 165: LAND for the one library branch indemma-libs fix/quiet-rest-1229 @ 0a6c00395f4257df67547957c45dc54a4df58cc0 (library main 59e58cf merged, suite 41 of 41, storage/rented/results/main-1229-165727-3234626). Live check ordered from Live testing (f2b3fbf8ccd2, ae92c168b4ea).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
