---
id: "FIX.2488"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_cave_shell_overhead.py: a look past the ways ends on rock"}
topic_plan: "self"
fast_check: "test_cave_shell_overhead.py"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
landed: "85a7f3d93955 2027-01-01"
landed_work: "1549c3363ae9"
stage: "live"
stage_note: "Missing to close: an independent review; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it)"
---

# FIX.2488 — Rest of the slit over a cave's lip: 120948 loses 30 looks, the ceiling's edge stands off the hall's sides at 63 corners
## Goal and scope

Request: the rest left by FIX.2443, measured 2026-12-31.
Outcome: from a cave beside a built hall nobody looks into nothing above the side of the hall.

## Acceptance

- Over every jamb corner of the map, the looks that end in nothing are counted before and after; what is left is named with its cause.
- The shell grows by no more than one percent in triangles.

## Validation

Test: test_cave_shell_overhead.py. Independent review 382b on 2027-01-01 (storage/topics/bugfixing-1230/review-392-397.md). After the bake a look up from a cave at a hall side.

## Decisions and evidence

Mended: face and lip over the whole hollow beside a built side (bake/cave_shell/mesh.py headed(), rock_lid(); in fix/land-bake-d-0101). Looks into nothing 70854 of 131403 before, 1123 of 138537 after; corners with one 787 before, 217 after: not at zero, the rest stays open here. Waits for the next bake.

## Handoff / resume

Updated: 2027-01-01 (CET)
Next action: land, then close
