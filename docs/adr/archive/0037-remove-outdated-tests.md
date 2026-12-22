# 0037 — Outdated, duplicate or drifted tests are removed, not repaired
Status: superseded by 0518
Date: 2026-11-08   Decided by: the user via the coordinator
Tags: tests, process

## The user's words
Recorded as: fully outdated -> remove; duplicates another -> remove; complicated setup not matching its original goal -> remove.

## Decision
A red test that is fully outdated, duplicates another, or whose setup no longer matches its original goal is deleted
(with its tiers line) in the fix commit, saying why. Only tests whose rule is still current are repaired.

## Why
Repairing drifted tests spent nights on reds that guarded nothing.

## Consequences
Extends [0021](0021-tests-guard-rules.md). Tests only: data is never dropped ([0055](../0055-never-drop-data.md)).

## Sources
The coordinator's notes, 2026-11-08.
