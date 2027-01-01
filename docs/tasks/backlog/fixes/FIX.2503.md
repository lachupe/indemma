---
id: "FIX.2503"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_land_place.py: cliff_near and laid_mini without sheer ground"}
topic_plan: "self"
fast_check: "test_land_place.py"
deep_check: "next normal bake"
landed: "756f706accaa 2027-01-01"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of reviews 392-407", "model": "Fable 5.2", "day": "2027-01-01", "sha": "756f706acc", "verdict": "land", "check": ["test_land_place_step.py"], "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "756f706accaa 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2027-01-01"
---

# FIX.2503 — Far view: a miniature drawn without its sheer ground stops the bake (cliff_near reads None)
## Goal and scope

Request: found by the one-time type check of BAKE.136; the user, 2027-01-01, answered "fine" to closing that ticket after being told this mistake gets its own small ticket.
Outcome: `cliff_near()` in bake/far/land_place.py:429 handles a miniature without sheer ground. Its branch for `sheer is None` reads `sheer.shape`, so it raises AttributeError in place of giving "cliff seen everywhere".
Depends on: none.
Constraints: docs/contracts/bake-rules.md; the same bytes for every miniature that has its sheer ground. The change wakes the steps that read this file, so it goes with the next far view change, never with a bake of its own.

Fact and owner: none new.

## Acceptance

- `laid_mini()` with a drawn miniature whose `sheer` is None lays its cliff over the whole miniature, or `sheer` stops being optional there and a piece without it is refused by name. The fixer finds out whether such a piece can still come from the store and chooses by that.

## Validation

`cliff_near()` and `laid_mini()` without sheer ground in test_land_place.py; then the next normal bake.

## Decisions and evidence

- `cliff_near()` is called from `flat_cliff()` (guarded against None) and from `laid_mini()` at line 511 (not guarded). `Drawn.sheer` is None by default and when the unpacked piece has none (bake/far/land_drawn.py:71, 325).
- bake1231b passed without hitting it. In since a3f58010a9 (PERF.216).

- 2027-01-01: every piece made today carries its sheer ground (`land_drawn.drawn()` always passes it); only a piece written before a3f58010a9 lacks it, and a changed code sum makes those anew. So the branch is dead code today. Likely repair: `sheer` is no longer optional. Not put into BAKE.249, because step 10 reads land_place.py and would wake too.

## Handoff / resume

Updated: 2027-01-01 Europe
Commit: none (ticket only)
Implemented: nothing yet
Validation: none
Next action: fix with the next far view change
Blockers / unverified: whether a piece without sheer ground can still occur

## Independent review 2027-01-01 · 756f706acc · independent reviewer of reviews 392-407

- reviewer: independent reviewer of reviews 392-407
- model: Fable 5.2
- day: 2027-01-01
- sha: 756f706acc
- verdict: land
- check: test_land_place_step.py
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
