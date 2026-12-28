---
id: "FIX.2110"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"test": "check_mask_cells never reads the terrain mask before it is filled; the cause is named"}
topic_plan: "self"
fast_check: "terrain_smoke"
deep_check: "quick_gate.sh --landing"
review: {"reviewer": "Opus reviewer ae327460290f42766 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6aa5af2f2b91", "verdict": "land", "check": ["terrain_smoke"], "source": "storage/bugfixing-ten-1227/review.md, Round 3", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
implementers: ["Bugfixing Ten 1227", "Sonnet worker fix-2110", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "handed-over"
branch: "fix/bugfixing-ten-joint-1228@d0814097f36cfacd79a7787b7036e87e8f177b77"
worktree: "bugfix-lead-1227"
stage_note: "reviewed and gated on the joint branch of eight fixes; no bake"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-joint-1228@d0814097f36cfacd79a7787b7036e87e8f177b77", "started": "2026-12-28T00:39:29Z"}
---

# FIX.2110 — terrain_smoke check_mask_cells sometimes reads the terrain mask while it is still empty and fails
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The cause of the empty terrain mask is named with evidence, not guessed.
- `check_mask_cells` reads the mask only once it is filled, by a condition and not by a longer fixed wait; repeated runs of terrain_smoke pass.

## Validation

Test-only proof: terrain_smoke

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

## Evidence

tests/terrain_smoke.gd:1148 in check_mask_cells(): 'Out of bounds get index 0 (on base: PackedByteArray)'; terrain._mask_base was empty. Once on fix/hand-records-1227 @ fee30017eb (arch rented/results/fix-hand-records-1227-1227-190548-1388815), passed alone on the same commit and on the commit before. Likely the test does not wait for the mask; not proven. The branch changed no terrain code. Bugfixing (aa55e664) knows.

## Independent review 2026-12-28 · f82c4f7597cf · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: f82c4f7597cf
- verdict: land
- check: terrain_smoke
- remaining: repeated runs are owed
- source: storage/bugfixing-ten-1227/review.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Independent review 2026-12-28 · 6aa5af2f2b91 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6aa5af2f2b91
- verdict: land
- check: terrain_smoke
- source: storage/bugfixing-ten-1227/review.md, Round 3
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
