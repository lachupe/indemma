---
id: "FEAT.734"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "A peak hour exits 3 and proposes something else; off-peak exits 0"}
topic_plan: "self"
fast_check: "test_deepseek_price.py"
deep_check: "tools/deepseek_price.py against the official page"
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
