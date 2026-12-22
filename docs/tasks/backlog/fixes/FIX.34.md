---
id: "FIX.34"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.34"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2622-2626"
closed: "2026-11-02"
---

# FIX.34 After renting (disconnected) the map can't be travelled

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2622 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2622–2626

- **FIX.34 After renting (disconnected) the map can't be travelled** (F H · U H · I M · C S) *the user, live test
  2026-10-03 (the same session)*: once the character has rented and the link to MUME is down, the user cannot move
  around the map any more. Wanted: a mode switch back to free travel (explore the map offline: travel camera, walking
  or flying room to room by click and keys, as before connecting), entered by itself on disconnect or by a visible
  toggle, and left when a character enters the game again.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
