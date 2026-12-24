---
id: "FIX.1617"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Performance"
verification: {"measurement": "After the world opens on the laptop, land.base holds no frame over 50 ms and the main thread never waits on a land job"}
topic_plan: "self"
fast_check: "tests/ground_base_wait_smoke.gd"
deep_check: "the frames of the next play session on the laptop"
implementers: ["07c3dd08-f294-4b79-8931-6232011552d1", "Performance"]
stage: "handed-over"
branch: "fix/land-base-wait-1223@2fb730ea8e6d99866a93981dd2b86aacb4af3780"
worktree: "mume3d-wall-facts"
stage_note: "Gate passed on the rented machine, review LAND. Not measured on the laptop; M2 and M3 of the review left."
assignment: {"session": "07c3dd08-f294-4b79-8931-6232011552d1", "name": "Performance", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-wall-facts", "branch": "fix/land-base-wait-1223@2fb730ea8e6d99866a93981dd2b86aacb4af3780", "started": "2026-12-24T00:21:15Z"}
---

# FIX.1617 — The game freezes 12 to 17 s once after the world opens: the land's base mask waits for every queued land job
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- After the world opens, no frame spends more than 50 ms in `land.base` in a play session on the laptop.
- The loading panel stays, still moving, until the land's base is taken, for at most 90 s.
- With Discovery switched on at login the base is made again in the background and no undiscovered place shows meanwhile.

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
