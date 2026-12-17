---
id: "FIX.29"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.29"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2587-2592"
stage: "user"
stage_note: "verified by shots 2026-11-22: Code on main: Inventory.ground_target() builds the numbered target (inventory.gd:664-690), Butcher is a corpse verb (subject_verbs.gd:78); inventory_smoke check"
verified_before: "2026-12-02"
---

# FIX.29 Butchering the second corpse from the inventory

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2587 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2587–2592

- **FIX.29 Butchering the second corpse from the inventory** (F H · U M · I M · C S) *the user, live test 2026-10-03
  (the same session)*: with two corpses the inventory's butcher acts on the first only; there is no way to pick the
  second. Every verb on a row of the inventory, a container or the room card should send MUME's numbered keyword for
  that row (`butcher 2.corpse`, `get 3.sword`), counted the way MUME counts (the order MUME lists them).
  Also: a corpse's menu and card (right click, the thing card, in the room and the inventory) have no **Butcher**
  verb; add it to the corpse's verbs (the user, same session).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: Inventory.ground_target() inventory.gd:664-690; Butcher corpse verb; shots verified 2026-11-22.
