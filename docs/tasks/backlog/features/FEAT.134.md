---
id: "FEAT.134"
kind: "feature"
status: "open"
priority: "P2"
area: "review/tests"
legacy_id: "FEAT.134"
owner: "unassigned"
---

# FEAT.134 — Review 2026-10-28, tests: 18 ticket drafts to split and run (TEST.1-18)

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: TEST.3/TEST.13 are green-main tools. (planner, indemma-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

The review day of 2026-10-28 (the user: "I want to run full code, architecture, rendering, tests, agentic coding
review"; "make sure you have all your findings either in one ticket for later separation and execution or already
split tickets"). This ticket holds every tests finding of that review for later separation: 18 drafts, each
a full ticket body (source to remove, places, fix as one API or one path, contract test, effort, the ticket it
extends) in `indemma-knowledge/proposals/review-2026-10-28/tests/tickets.md`, ranked and argued in `report.md` beside
it (indemma-knowledge commit 7fb3d35). Every draft was found by a slice reviewer and checked by a separate refuter on
main 1eba25d69; the report's section "What the refuters corrected" says where a draft was narrowed.

The drafts, in the report's order (draft names, not ids: a draft becomes a FIX or FEAT with a new id when split):

- TEST.1 — One Python test runner and a picker that reaches by imports, not words
- TEST.2 — float_smoke sampled, serial tests first, and the jobs question put to the user
- TEST.3 — Compare a branch's reds with the nearest recorded main, record main from the verifier, and name the known reds
- TEST.4 — A tier says what a test reads: --map only to map tests, the fixture halves to fast, `long` as its own word
- TEST.5 — One owner per derived file: a manifest of generated layers and one freshness check; equivalence tests compare like with like
- TEST.6 — One test clock: no real-time waits for game constants, fail-fast waits, memory-independent windows
- TEST.7 — Rules over selectors: the room-id lists, counts, asset names and md5 goldens go
- TEST.8 — Finish T4: one fixture layer (made-up map, recording link, boot, fight room) with a lint that only shrinks
- TEST.9 — Python tests: one support module and one map-room loader
- TEST.10 — Test code out of tools, tools off tests
- TEST.11 — Delete what cannot fail: identity compares, retired oracles, dead helpers and fixtures
- TEST.12 — The hand lists behind the gate: one tiers parser, the bake set from imports, recorded deps that are checked, and no machine paths in inbox records
- TEST.13 — One owner runs the broad tiers: a scheduled runner over fast, map, nightly and capture, every red through one path, and staleness said where agents look
- TEST.14 — The C++ twins inside the gate: one twins table, a build that can fail, a skip that is not a pass, and one source for the lists and the dispatch
- TEST.15 — The tree's state is one fingerprint: in the cache key, in every results file, and in the verifier's comparisons; a failed pull, import or build is NOT FINISHED, not a red
- TEST.16 — One search per head over the set of reds, with one verdict function: TIMEOUT its own kind, a budget, nocache at the boundary, and a flaky record
- TEST.17 — TEST.7 widened: the constants that grew back, the second refreeze path, the dead golden reader, the regenerated fixtures, and the rule written where authors read
- TEST.18 — tiers.txt lines that drop, repeat or can only be red: one parser that refuses duplicates, and contract tests over variants, nightly and live lines

## Acceptance

- Each draft is split into its own FIX/FEAT (keeping the draft name in the title), merged into an existing ticket it
  extends, or closed here with a reason.
- This ticket is done when no draft is left unsplit.

## Validation

None of its own: each split ticket carries its own.

## Decisions and evidence

- First to split: TEST.1-TEST.3 (the gate's serial Python step, float_smoke's 601 s timeout, branch reds against main's), then TEST.13 (no owner runs the broad tiers).
- Map of the code all reviews read first: `indemma-knowledge/proposals/review-2026-10-28/map/MAP.md`. Its D2 ("ten-plus
  ground-height functions") overstates: checked 2026-10-28, `GroundHeight` is the one API (212 calls in 70 files);
  what is left is ARCH.13.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: dirty (this file)
Implemented: nothing; umbrella only
Validation: none
Next action: split the first items named above
Blockers / unverified: none
Proposed TODO / changelog text: none

Cleanup 2026-12-01: left open. Its drafts were never filed as separate records (the draft names TEST.n, AGT.n and PERF.n are not record IDs; the PERF.n records in docs/tasks/backlog/perf are other tickets that reuse those numbers, PERF.1 being the load test tour), so there is no list to supersede it by. Split the drafts into FIX/FEAT records, or close this record by a decision.

## Triage against main, 2027-01-02

Each draft checked against main c625f2ff3c by a reader (searches and file headers, confidence marked per row): 9 done, 1 stale, 7 still true (TEST.13 with 15 and 16, 6, 8, 9, 11 and more), 1 unsure (TEST.4). Table with evidence and the list of what is still worth filing: <storage>/topics/reviews-0102/old-drafts-triage.md. No ticket filed from it yet; the unsure ones are settled before this umbrella closes.
