---
id: "FIX.67"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.67"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1951-1960"
closed: "2026-11-02"
---

# FIX.67 Bree: the Westhill block two cells south, An Old Garden and its house squeezed into Westhill Way

## Current triage

Bree hand moves implemented; every exit meets and no overlap measured, but explicitly unseen.

Evidence: ["TODO.md:1951", "tools/place_by_hand/bree_city.json"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1951–1960

- **FIX.67 Bree: the Westhill block two cells south, An Old Garden and its house squeezed into Westhill Way** (F H · U H ·
  I M · C S) *the user, screenshot 2026-10-04 at Westhill Way (#117674)*. Today Entrance to the Westhill (117667,
  241,-103) jumps south to Hill Road Passage (117666, 241,-106), with the two parts of the city apart. The user:
  - the user's two asks (garden and house as one miniature; the block two cells south): done as hand data below; history in docs/history/todo-done-2026-10.md
  **Done as hand data 2026-10-04** (tools/place_by_hand/bree.json): the 22 rooms of the block outside a space (Chazan's
  house follows its anchor) two cells south; Westhill Way (117674) in the north third of its cell (240,-105), the hand
  miniature nook:map:120170 (An Old Garden over A Cluttered House, a third each) in the two thirds south of it, door on
  the street's south side (by=hand, parent Bree's frame). `geo verify --area=Bree`: jumps 1 → 0; every exit of the block
  meets; no room overlaps another. The footprint is 10.66 units deep, not 10.667: at a third exactly, float error made
  its claim reach the Mayor's Office's cell south of it and halve that house. Unseen: no picture.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
