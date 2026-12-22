---
id: "FIX.133"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.133"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2812-2820"
closed: "2026-11-02"
---

# FIX.133 The farm house off the Old Farm Track: a gap in the foyer's walls, a stone arch, the bedroom beside the foyer

## Current triage

Farmhouse fixes landed; Hay Loft placement proposal still unapplied, plus plain-wall visual check.

Evidence: ["TODO.md:2812 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2812–2820

- **FIX.133 The farm house off the Old Farm Track: a gap in the foyer's walls, a stone arch, the bedroom beside the
  foyer** *the user, 2026-10-11, with screenshots inside the Foyer of the Farm House (117467): "check must check
  directions as well... First check is direction, then all the rest. If direction says up, it is up. However it
  might be actually to the west, if its in open or some mine tricks, or description says otherwise, but most of the
  time it is just up!"; a way up between rooms not stacked: "ONE narrow stair in the lower room facing the upper room;
  the upper room shows only the arrow"; the door "an ordinary farmhouse door, set flush in the wall"*. **Done
2026-10-11, branch farm-and-directions** (9f3f901e), by hand (tools/place_by_hand/farm_house.json), tests/farm_house_smoke.gd; history in docs/history/todo-done-2026-10.md
  - Open: no picture taken (the plain wall beside the kit walls); the Hay Loft (117494) over the Wooden Barn (117488)
    is the same flattened storey (a stack proposal, not applied).

## Handoff

### 2026-10-15 night-places (branch night/places): the Hay Loft is over the barn already

The open stack proposal needs no hand line: S-7's house of the barn (found.json house:fp:7ab88eeaa684, drawn at full
scale in the Barnyard, patch:mume:8222468) stacks the Hay Loft (117494) as its storey 1 straight over the Wooden Barn
(117488) at 204,-52 (place_by_hand.py check over the shipped layers; MMapper drew it at 203,-53). tests/farm_house_smoke.gd
now holds it (same middle, one storey's height over: ok). What stays open is the look only: the plain wall beside the
kit walls in the foyer (117467) and the barn and loft. Look at: the Foyer of the Farm House (117467), the Wooden Barn
(117488) and its rope ladder up to the Hay Loft.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
