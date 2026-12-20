---
id: "FEAT.697"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Token counts, coverage and landing links are accurate for synthetic usage records and real board events"}
topic_plan: "self"
fast_check: "tests/test_status_usage.py checks deduplication, totals and missing usage"
deep_check: "Serve the page locally and compare with CLI footer counts and board landing events"
---

# FEAT.697 — Status board shows token usage for coordinator runs and reviews
## Goal and scope

User on 2026-12-20 asked “Can we also measure, how much tokens do the coordinator runs cost us? reviews?” and “And yes, please add token usage page”. Show local usage on demand alongside agent efficiency. Preserve ADR 0366 board communication and existing routing.

## Acceptance

- Show daily provider totals and individual coordinator and reviewer usage with cache reads separate.
- Relate coordinator usage to distinct successful landings and identify runs without recorded landings.
- Label missing counters and external review estimates. Keep transcript text private and avoid scanning it on board refresh.

## Validation

tests/test_status_usage.py and tests/test_status_page.py cover attribution, deduplication, navigation and missing data. Compare a local served page with coordinator log totals.
