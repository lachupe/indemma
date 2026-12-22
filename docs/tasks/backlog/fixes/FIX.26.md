---
id: "FIX.26"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.26"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2560-2566"
closed: "2026-11-02"
---

# FIX.26 Mobs appear and vanish without walking in or out

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2560 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2560–2566

- **FIX.26 Mobs appear and vanish without walking in or out** (F H · U H · I M · C S) *the user, live test 2026-10-03
  (the same session as FIX.23-25)*: a creature that enters or leaves the room pops in or out at once ("like insta").
  Expected: an arrival walks in from the side MUME names ("An orc arrives from the north") to its place, a departure
  walks out by the exit it takes ("leaves north") and fades at the edge; no direction known: a short fade. Check
  whether the arrival/departure lines reach the client with a direction (MMapper's Room.Chars add/remove and the
  movement lines), whether the zone preload (P.5) or the figure pool (38c0bf8e) skips the walk, and FIX.13 (the exit
  timing) and 7.8 (arriving bodies). Capture to come from the user.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
