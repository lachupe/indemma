---
id: "FIX.33"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.33"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2617-2621"
closed: "2026-11-02"
---

# FIX.33 Shops without a shopkeeper figure: the stables

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2617 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2617–2621

- **FIX.33 Shops without a shopkeeper figure: the stables** (F H · U M · I M · C S) *the user, live test 2026-10-03
  (the same session)*: some shops have no shopkeeper mob to click, the stables for one, so the keeper's card (Trade,
  buy a mount) has no figure to open from. Offer the shop's verbs where MUME's room says it is a shop or stable (the
  room's flags or text, the stable's "list"/"buy" lines) without a keeper: on the room card's header or a place marker
  (a stable sign or hitching post) that opens the same card.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
