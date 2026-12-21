---
id: "FIX.1399"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "small"
verification: {"scenario": "key_hints_smoke over a full fight band at 1920x1080 and 1280x720: no two hints overlap, every icon button named with its current key"}
topic_plan: "self"
fast_check: "tests/key_hints_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
---

# FIX.1399 — Key hints on Alt never overlap, and the lower right's icon buttons have names
## Goal and scope

Request: the user, 2026-12-21, on the UX review:
```
* The 12 icons at lower right have no labels.
* The hold-Alt key hints overlap each other.
Yes, correct, noticed too
```
Outcome: every hint readable while Alt is held, and the lower right's icon buttons say what they are. Today KeyHints.place() only steps a bubble upwards, so bubbles pile over the fight bar; SystemButtons give no KeyHints hint at all, only a tooltip.
Constraints: ADR 0115 and 0226 (no explanatory tooltips in play), ADR 0117.

## Acceptance

- With Alt held in a fight no two hints overlap and none covers another control's words.
- Each icon button shows its name and its current key with Alt held.

## Validation

- Test: key_hints_smoke over a full fight band.
- Picture: hold Alt in a fight, 1920x1080 and 1280x720.

## Decisions and evidence

- Pictures of the fault: <storage>/topics/ux-review-1221/fight/.

## Handoff / resume

Updated: 2026-12-21 (CET)
Commit: none
Implemented: nothing yet
Next action: design the placement, then build
