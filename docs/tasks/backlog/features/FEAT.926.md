---
id: "FEAT.926"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.926 — Cheaper pictures: take them only for looks, answer the rest by checks, one picture runner per build
## Goal and scope

Request: the user, 2026-12-31: "Given our experience, can we improve screenshots taking somehow? For example, start with
classification of cases where we need screenshots - may we go without? Testing in a different way?" and then "Write down a
ticket to improve all of this". Before that: fewer parallel sessions and a rented machine only for a large push.
Outcome: picture runs are the exception, used to judge looks; other questions are answered by checks on the built room; the
pictures that remain cost less. Out of scope: changing what a user's request picture shows (ADR 0438).
Depends on: PERF.304 (memory of a picture run) for more than one at a time.
Constraints: ADR 0294 (a landed ticket reaches the acceptance page without pictures only by the user's word) holds until the
user gives that word for a class below. Off screen only.

## Proposed classes (Claude's proposal, not decided)

| Question the run answers | Picture | Instead |
|---|---|---|
| Is it there, closed, not floating, reachable | no | headless check of the built room (census tools) |
| Did anything change that should not have (speed, refactor) | only on a difference | compare room fingerprints (tools/room_fingerprint.gd, to verify) |
| Why is this broken (probe branches) | rarely | text dump of the room's pieces and positions |
| Is the fix visible | one "after" view | stored "before" of main, per commit and view |
| Does it look good | yes | - |

For the runs that remain: one game start serves many views (the capture console's queue, `--capture-inbox`, FEAT.355),
possibly one runner per build for all sessions; render a batch of finished branches together; after one failed run find the
cause before queueing again.

## Acceptance

- A census of the last 100 picture runs gives each a class, with its ticket and what question it answered; the share that
  needed no picture is stated.
- The user decides per class whether a passing check replaces pictures (ADR for the decision).
- Skills that order pictures (indemma-take-pictures, indemma-verify-tickets, indemma-review) say which class needs them.
- Picture-run machine time and waiting time are measured before and after.

## Validation

The census file and the before/after numbers; a check written for a class is proven red on a known broken room.

## Decisions and evidence

Partial sample, from run-log lines seen on the rented machine vast-9950x, 2026-12-25 to 12-31 (not a full census; the
machine is gone):

| Run type | Runs | Median wait | Median run | Total | Non-zero exit |
|---|---|---|---|---|---|
| Pictures | 63 | 702 s | 309 s | 8.4 h | 17 |
| Tests | 45 | 2 s | 182 s | 2.9 h | 21 (red tests included) |
| Gates | 24 | 2 s | 208 s | 1.5 h | 15 (red gates included) |

A picture run on main peaked at 14.4-15.2 GB from 2026-12-28, against about 11.5 GB before (PERF.304).

## Handoff / resume

Updated: 2026-12-31 CET
Commit: none
Implemented: nothing
Validation: none
Next action: census of the last 100 picture runs (one Sonnet worker; status board run records and ticket texts).
Blockers / unverified: the user has not asked for the work to start.
