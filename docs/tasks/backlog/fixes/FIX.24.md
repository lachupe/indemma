---
id: "FIX.24"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.24"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2548-2553"
closed: "2026-11-02"
---

# FIX.24 Clicking a character in the account's list does nothing

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2548 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2548–2553

- **FIX.24 Clicking a character in the account's list does nothing** (F M · U H · I M · C S) *the user, live test
  2026-10-03 (the same session as FIX.23)*: only the Play button acts. Wanted: read MUME's account menu (what it offers
  per character: play, and whatever else the menu lists) and design what a click (and a double click) on a character's
  row does: select it with Play then acting on it, a double click playing it, a right click or a small card with the
  menu's other choices for that character. A short design note with options for the user first (the account list's
  code: the 11.9 client screen and MMapper's account-menu parser), then build.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
