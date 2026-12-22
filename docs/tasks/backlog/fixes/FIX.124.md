---
id: "FIX.124"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.124"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1338-1341"
closed: "2026-11-02"
---

# FIX.124 The rings under every figure, subtler

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:1338 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1338–1341

- **FIX.124 The rings under every figure, subtler** *the user, 2026-10-09: of the rings, "Keep, but subtler"*. **Done
  2026-10-09** (df1c5e74): the ring at the feet is thin (0.38-0.44) and half seen through, and only a figure fighting the
  player or one MUME marks an ally or an enemy wears it (RoomOccupants.ring_matters()); the group's, a follower's and the
  target's own rings are unchanged. Unverified in the game.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
