---
id: "FIX.2403"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-bc"
track: "Bugfixing"
verification: {"measurement": "Kept names carry an order that cannot tie or swap"}
topic_plan: "self"
fast_check: "test_records.py"
deep_check: "landing gate"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "mume-bc"]
stage: "in-progress"
branch: "fix/reds-1230"
worktree: "mume3d-bf-964"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "mume-bc", "machine": "archalpha", "worktree": "mume3d-bf-964", "branch": "fix/reds-1230", "started": "2026-12-30T16:35:24Z"}
---

# FIX.2403 — test_records: two texts kept in the same moment come back in either order
## Goal and scope

Request: seen in the rented landing gate of fix/2240-2258-stairs-patches-1230 @ 01968505cf on 2026-12-30 (12:11); the branch touches no records code and other gates the same day passed.
test_a_second_refused_edit_keeps_the_first_kept_text (tests/test_records.py:264) expects ab before ac and got ac before ab. Cause not traced; suspected: the kept files' names (keep_aside() in tools/records.py) or the test's kept() do not give an order when two are written in quick succession.

## Acceptance

- The test passes 50 times in a row beside other load, or the kept names carry an order that cannot tie.
