---
id: "FIX.13"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.13"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2475-2481"
closed: "2026-11-02"
---

# FIX.13 Mobs leave by the right exit: tune it live

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2475 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2475–2481

- **FIX.13 Mobs leave by the right exit: tune it live** (F L · U L · I M · C S) *live*. Both halves
  landed 2026-09-29: MMapper names the mover on every `move_in`/`move_out` (a synthesized
  `character` child where MUME did not tag one, group labels off) and reads others' "flees head
  over heels" (`c61b6fb9`); the client pairs by name, waits 0.4 s for a late line, re-aims a
  walking figure, walks it to the drawn door and runs a fleeing one out. MMapper adds no delay
  between the element and the GMCP Remove. Left: measure that delay in a real session and tune
  `RoomOccupants.LATE_HINT_SECONDS` / `REROUTE_SECONDS` to it.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
