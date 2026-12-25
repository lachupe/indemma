---
id: "FIX.1353"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A dry room over a water room joined by its own way down gives no shared-cell warning, and one without that way still does"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
landed: "76766a4e4085 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1353 — A dry room over a water room in the same cell counts as two rooms in one cell
## Goal and scope

Request, the user's words:

- MAPEDIT.1460, 2026-12-17, 110713 Narrow Pier:
  > move the pier more to the south, to the ground (almost) and room down shall be squeezed in with it to the north
- MAPEDIT.568, 2026-11-12, at 110704:
  > It seems the layout should be slightly different. The pier is above 110704. It should be taken out of the miniature, it seems, and placed out there in the world, likely together with 110637 (east of the pier, above water as well?)
- MAPEDIT.568, 2026-11-20, at 110704:
  > make the pier smaller, make it take like 0.5 southern part of the room

Outcome:

`warn_shared_cells()` and the editor's clash list share one narrow rule: a dry room inside a water room's rectangle, smaller than it, with a
way down to it, is by design. (Narrowed 2026-12-22: the earlier wording, any dry room with a way down to water, also covers 129 ways of
ledges, plateaus and cellars and would hide a real collision.)

Area: layout checks. Priority: a finished edit waits for it.

### Symptom

With the pier 110713 over 110704 the layout warns "2 rooms in one cell, (51, -87, 0)", and `tests/big_places_smoke.gd` fails on any layout warning.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Proven by running it: `warn_shared_cells()` in `bake/layout_py/space_nesting.py` has no exemption like `OpsClashes.deck_over()` (`tools/edit/ops_clashes.gd:56`).

## Acceptance

- Made-up case: a pier over water joined by its way down gives no warning. The same two rooms without that way still warn.
- A dry room as large as the water room, or one reaching out of its rectangle, still warns.
- 110713 and 110704 share the cell, and the smoke passes.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
narrow-pier:110713:orbit:0:0.9:24
narrow-pier-side:110713:orbit:90:0.4:20
```

## Decisions and evidence

- Map edits: MAPEDIT.1460, MAPEDIT.568
- FIX.593 moved the pier up because of this warning.

### Finished edits that wait for this

`<storage>/mapedit-batch/1221/wave2/lhun-a/spec-with-1460.json`, and HS.1065 in `<storage>/mapedit-batch/1221/wave2/lhun-a/rows-with-1460.py`. Correct that row's author first: it says "the user", and a worker wrote it.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Handoff 2026-12-22

Implemented on fix/1353-pier-over-water-1222 (af03311e9c, tip 5be167571e). One rule, fact layout.shared_place: land_read.shares_by_design() and its mirror SpaceNesting.shares_by_design(), asked by the layout's warning and the editor's clash list. Laid out in Python: no warning on the shipped layout nor with the held pier edit; one without the rule. Tests: tests/test_layout_spaces.py green; layout_order_smoke, clashes_smoke and big_places_smoke written or kept, not run (gate freeze). The pier edit also needs FIX.1426 (same branch) and HS.1065 (deck at 0.5) with its author corrected: a worker wrote it, not the user.

## Verification 2026-12-22: failed

The landing 89cca6448a11 names it in a `Fixes:` trailer, but its rooms (110713) printed the same before and after the package (tools/room_changes.py show FIX.1353): an unchanged room cannot pass, so it is open again.

## Note 2026-12-23

The fix (401875d6f2) is on main. It changes a layout warning and the editor's clash list, never a room, so the unchanged print of 110713 says nothing about it; bake1300 did bake, so the print rule alone cannot tell (FIX.1571). Checks: test_layout_spaces.py passed on 2026-12-23; layout_order_smoke, clashes_smoke. No review is on the record. That 110713 and 110704 share the cell comes with MAPEDIT.1460 (branch mapedit/1222-pier-cavern-1222).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
