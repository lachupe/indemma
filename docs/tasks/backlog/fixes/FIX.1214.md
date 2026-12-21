---
id: "FIX.1214"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Climb up to bridge with no drop beside deck is not turned into bank stairs"}
topic_plan: "self"
fast_check: "tests/test_way_encode.py"
deep_check: "none: synthetic bridge way rule test"
implementers: ["Stabilize lead (agy-ca702afd)", "agy-ca702afd"]
landed: "9055b80f9765 2026-12-20"
stage: "live"
stage_note: "Coordinator \u00b7 test-only proof unavailable, check scope and named tests in Validation"
---

# FIX.1214 — A climb up to a bridge with no drop beside the deck is still turned into a flight of stairs on the bank
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A climb up to a bridge with no drop beside the deck is not turned into a flight of stairs on the bank.
- Genuine drops beside a bridge deck keep their existing stair/climb behavior.

## Validation

- `tests/test_way_encode.py`

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: a new test: test_climb_to_bridge_no_stairs.py (to be written by the fix: a climb up to a bridge deck with no drop beside it is not turned into a flight of stairs on the bank).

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

## Capture

Room: unknown, ask the ticket's owner (a bridge room reached by a climb, with no drop beside the deck).

## Independent review

Reviewer: fresh reviewer dc65428c, 2026-12-20. Handed over at 9055b80f97; the message names no separate SHA for the review. That is the landed commit. Verdict: PASS. Original: status board, message 002b1549fdc9, from agy-ca702afd.
