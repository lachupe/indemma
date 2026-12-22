---
id: "FEAT.697"
kind: "feature"
status: "done"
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
review: {"reviewer": "01a29430-fbe0-7571-8ac7-84c7f5c212aa", "model": "GPT-6", "day": "2026-12-20", "scope": "3cceca6e19c031c367fefff071f4eaaebf0dcc104c94adb9e4c2371f51219615", "topic": {}, "checks": {"ticket-1": ["pass", "Local /usage?day=2026-12-20 reported six Codex reviewers with 414,790 new input plus 35,467 output equalling 450,257 and 10,208,139 separate cache reads. Individual rows distinguish both roles."], "ticket-2": ["pass", "tools/status_usage.py roster and render deduplicate landed commits and identify runs without recorded landings. The synthetic repeated landing counts once and real run 5e5d7714a263 lists three distinct board commits."], "ticket-3": ["pass", "Only GET /usage invokes collection. Escaped output omits private transcript content and labels external estimates separately. Reproduced a metadata-only reviewer and verified Unavailable and one missing counter after the fix."], "fast_check": ["pass", "tests/test_status_usage.py passed all four cases including duplicate Claude and Codex counters, missing counters and reviewer average."], "deep_check": ["pass", "Served local GET /usage?day=2026-12-20 returned 200 at e65df207ae. Coordinator logs matched 185,157 for 5e5d7714a263 and 202,871 for 2ef96422102a. Board landed events matched 25fad6c085, 5b3b91250f, a2508980ca and 9f36876955 respectively."], "test": ["pass", "Synthetic 79 input less 20 cached plus 6 output gave 65 per measured run. Missing reviewer excluded from average. Actual 167,104 new plus 18,053 output matched 185,157 with 6,902,512 reads separate for the three-landing run."], "regression": ["pass", "Reviewed landed diff and status_page callers. Board refresh could trigger expensive reads. The link only appears on a live board and only the separate host-checked handler loads usage. Invalid day rejected before collection. All 56 tests in tests.test_status_page and tests.test_status_usage passed on main."]}}
closed: "2026-12-20"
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

## Independent review 2026-12-20 · 9ab220e3656a 2026-12-20 · GPT-6 · 01a29430-fbe0-7571-8ac7-84c7f5c212aa

- ticket-1 pass · Local /usage?day=2026-12-20 reported six Codex reviewers with 414,790 new input plus 35,467 output equalling 450,257 and 10,208,139 separate cache reads. Individual rows distinguish both roles.
- ticket-2 pass · tools/status_usage.py roster and render deduplicate landed commits and identify runs without recorded landings. The synthetic repeated landing counts once and real run 5e5d7714a263 lists three distinct board commits.
- ticket-3 pass · Only GET /usage invokes collection. Escaped output omits private transcript content and labels external estimates separately. Reproduced a metadata-only reviewer and verified Unavailable and one missing counter after the fix.
- fast_check pass · tests/test_status_usage.py passed all four cases including duplicate Claude and Codex counters, missing counters and reviewer average.
- deep_check pass · Served local GET /usage?day=2026-12-20 returned 200 at e65df207ae. Coordinator logs matched 185,157 for 5e5d7714a263 and 202,871 for 2ef96422102a. Board landed events matched 25fad6c085, 5b3b91250f, a2508980ca and 9f36876955 respectively.
- test pass · Synthetic 79 input less 20 cached plus 6 output gave 65 per measured run. Missing reviewer excluded from average. Actual 167,104 new plus 18,053 output matched 185,157 with 6,902,512 reads separate for the three-landing run.
- regression pass · Reviewed landed diff and status_page callers. Board refresh could trigger expensive reads. The link only appears on a live board and only the separate host-checked handler loads usage. Invalid day rejected before collection. All 56 tests in tests.test_status_page and tests.test_status_usage passed on main.
