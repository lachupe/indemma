---
id: "FIX.64b"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.64b"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2042-2049"
closed: "2026-10-12"
---

# FIX.64b Both ways: the rule's icon

## Current triage

User accepted 12 building icon changes, and Long Hallway house seen off-screen 2026-10-08; culture/age model generation tracked separately in A.9.

Evidence: ["TODO.md:2040"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2042–2049

  - **FIX.64b Both ways: the rule's icon** (F M · U M · I M · C S): the displaced and house rules name a space's look
    after its entrance's kind (`icon: door`, "drawn as a door (its entrance)") when the rooms are a building; the code
    fix: a space of roofed rooms whose words say house, temple, hall, condo takes `house` (`tower` with three storeys
    or more), keeping `door` for a single doorway into the ground (crypts, barrows).
  **The user's answers, 2026-10-04 (to the Coordinator):** accept all 12 icon changes into found.json, "with a TODO to generate/find models for
    different cultures and ages (elven ruin, orcish new building etc)" (A.9).
  **Seen 2026-10-08 (branch walls, off screen at 3910):** A Long Hallway stands east of the King's Road as a small
  thatched house model, no longer a wall with a door; 16 rule spaces map-wide keep the door look.
