---
id: "FIX.2403"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"measurement": "Kept names carry an order that cannot tie or swap"}
topic_plan: "self"
fast_check: "test_records.py"
deep_check: "landing gate"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "mume-bc"]
landed: "c257659947be 2027-01-01"
review: {"reviewer": "Opus reviewer a1da8298dc96295d8 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "1622d181ccba", "verdict": "land", "check": ["test_records.py"], "remaining": "the 50 passes beside load are not shown", "source": "storage/topics/bugfixing-1230/review-307.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "landed": "c257659947be 2027-01-01"}
stage: "live"
stage_note: "Missing to close: the rest of the work: the 50 passes beside load are not shown; a review of what landed (510 commit(s) with changes after the judged 1622d181ccba) \u00b7 planned: measurement \u00b7 Kept names carry an order that cannot tie or swap"
---

# FIX.2403 — test_records: two texts kept in the same moment come back in either order
## Goal and scope

Request: seen in the rented landing gate of fix/2240-2258-stairs-patches-1230 @ 01968505cf on 2026-12-30 (12:11); the branch touches no records code and other gates the same day passed.
test_a_second_refused_edit_keeps_the_first_kept_text (tests/test_records.py:264) expects ab before ac and got ac before ab. Cause not traced; suspected: the kept files' names (keep_aside() in tools/records.py) or the test's kept() do not give an order when two are written in quick succession.

## Acceptance

- The test passes 50 times in a row beside other load, or the kept names carry an order that cannot tie.

## Independent review 2026-12-30 · 1622d181ccba · Opus reviewer a1da8298dc96295d8 (independent, read only)

- reviewer: Opus reviewer a1da8298dc96295d8 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 1622d181ccba
- verdict: land
- check: test_records.py
- remaining: the 50 passes beside load are not shown
- source: storage/topics/bugfixing-1230/review-307.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Note 2027-01-01

1 Jan 2027, by the builder: the review's one open point is met. test_a_second_refused_edit_keeps_the_first_kept_text passed 50 of 50 times in a row on arch under load (load average 7), test_records 36 of 36, on a checkout whose tools/records.py and test are origin/main's (b23d4ebf76). 1622d181cc is in main since land/release-060.
