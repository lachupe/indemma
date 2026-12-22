---
id: "FEAT.734"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "a804f28d-134f-5392-b6d0-40084d737db1"
verification: {"test": "A peak hour exits 3 and proposes something else; off-peak exits 0"}
topic_plan: "self"
fast_check: "test_deepseek_price.py"
deep_check: "tools/deepseek_price.py against the official page"
stage: "handed-over"
branch: "feat/deepseek-price"
worktree: "mume3d-deepseek-price"
assignment: {"session": "a804f28d-134f-5392-b6d0-40084d737db1", "name": "a804f28d-134f-5392-b6d0-40084d737db1", "machine": "archalpha", "worktree": "mume3d-deepseek-price", "branch": "feat/deepseek-price", "started": "2026-12-22T17:18:30Z"}
implementers: ["a804f28d-134f-5392-b6d0-40084d737db1"]
review: {"reviewer": "indemma-reviewer (opus)", "day": "2026-12-22", "sha": "ad034d83a35d", "verdict": "land", "check": ["test_deepseek_price.py"], "source": "review report: peak refusal, page parsing and daily stamp confirmed", "topic": {}, "recorded_by": "a804f28d-134f-5392-b6d0-40084d737db1"}
---

# FEAT.734 — DeepSeek runs check the peak price first and propose something else
## Goal and scope

Request (the user, 2026-12-22): "Yes, add helper, add this check into the skill, may be tabullar. table may be checked once
daily over the tool / site. And then, if it is costly, the skill should check back on the caller and propose to use
something else first."
Outcome: skill indemma-deepseek with the price tables and tools/deepseek_price.py, run before every dsh run.
Constraints: ADR 0533.

## Acceptance

- In a weekday peak hour the check exits 3 and proposes a Sonnet worker, waiting, or `--peak-ok`; otherwise it exits 0.
- Once a day the tables are compared with the official page; a difference exits 4.

## Validation

test_deepseek_price.py

## Handoff / resume

Updated: 2026-12-22
Implemented: skill, tool, test, ADR 0533.
Blockers / unverified: billing of a request crossing a peak boundary is not stated by DeepSeek.

## Independent review 2026-12-22 · ad034d83a35d · indemma-reviewer (opus)

- reviewer: indemma-reviewer (opus)
- day: 2026-12-22
- sha: ad034d83a35d
- verdict: land
- check: test_deepseek_price.py
- source: review report: peak refusal, page parsing and daily stamp confirmed
- recorded_by: a804f28d-134f-5392-b6d0-40084d737db1
