# 0149 — Detector counts are report-only: a rise is analysed and filed as a ticket, never a landing failure
Status: superseded by 0518
Date: 2026-11-28   Decided by: the user
Tags: tests, landing, bake, process

## The user's words
> No, they should be analyzed and raised as ticket / issue.

(Answer to: should the detector counts, the census bands in `data/count_bands.json`, `cave_shell_census`,
`side_closers_census`, `cave_owner_census` and `entrance_report`, fail a landing when they rise?)

## Context
[0137](0137-counting-checks-warn-in-a-band.md) made a counting check warn inside a band and fail past its fail band;
[0032](0032-ratchets-rise-only-by-users-word.md) kept a ratchet from rising without the user's word. Both turned a
rising count into a stopped landing, though a count only says "look here"; it does not say a rule is broken.

## Decision
- The detector counts are report-only. A rise never fails a landing or a package.
- A rise is analysed (what changed, whether it is a real defect or a better detector) and, if it matters, filed as a
  ticket or issue with the numbers.
- Rule checks stay hard: hand statements, the map match, keys and staleness, and the pits any map must avoid fail on
  their first item, as in 0137.

## Why
The user: counts are for analysis and tickets, not for blocking a landing.

## Consequences
Supersedes the fail band of [0137](0137-counting-checks-warn-in-a-band.md) (its rule-check half stays, restated above)
and the landing-blocking half of [0032](0032-ratchets-rise-only-by-users-word.md) for counting checks. Rows in
`data/count_bands.json` keep their base and warn band as a report. Open: the code that fails past a fail band is
removed in a follow-up.

## Sources
The coordinator's notes, 2026-11-28; `data/count_bands.json`; ADR 0137, 0032.
