---
id: "FEAT.697"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Token counts, coverage and landing links are accurate for synthetic usage records and real board events"}
topic_plan: "self"
fast_check: "tests/test_status_usage.py checks deduplication, totals and missing usage"
deep_check: "Serve the page locally and compare with CLI footer counts and board landing events"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
landed: "9ab220e3656a 2026-12-20"
proven: "e65df207aef2 2026-12-20 test_status_page.py,test_status_usage.py"
proof_landing: "9ab220e3656a 2026-12-20"
stage: "live"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.697"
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

## Independent pre-landing review 2026-12-20

Fresh Codex indemma-reviewer review697 sent verdict LAND directly to coordinator in message 1d6990192c4f for 9ab220e365. Reviewer verified the correction for missing usage, all 56 tests, and CLI totals against landed events. Formal completion review follows landing.
