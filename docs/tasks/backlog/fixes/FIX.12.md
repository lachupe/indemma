---
id: "FIX.12"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.12"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2471-2474"
closed: "2026-11-02"
---

# FIX.12 Gaps in miniatures in Discovery mode, what is left

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2471 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2471–2474

- **FIX.12 Gaps in miniatures in Discovery mode, what is left** (F M · U S · I S · C S). Done 2026-09-29 and
  2026-09-30 (CHANGELOG; `discovery_smoke`): the land runs over a room not entered, and a miniature's root is built
  again when its rooms drawn change (`MapWindow.drawn_signature()`). Left: look at one live (a cellar house and an
  instance) with Discovery on.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
