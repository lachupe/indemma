---
id: "LEGACY-the-second-run-s-new-mume-lines-for-the-parsers"
kind: "feature"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "LEGACY-the-second-run-s-new-mume-lines-for-the-parsers"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2732-2746"
---

# The second run's new MUME lines, for the parsers

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2732–2746

- **The second run's new MUME lines, for the parsers** (all-2026-10-03-134913.log; the next account's job): the
  practice limit (FIX.40, done); "The gate seems to be closed." (a step refused by a closed door); "You don't see a
  second rack."; "Clint says 'Greetings, I am Clint. At your service.'" and "Clint bows before you." on examine;
  "The night has begun." with the prompt's `*` turning `!`; "The deepening gloom announces another sunset outside.";
  "The coach from Tharbad has arrived."; the inn's "It will cost you 27 copper pennies per day.", "You have enough
  money for five months.", "The innkeeper stores your stuff in the safe, and helps you into your chamber."; a
  creature's name in Room.Chars ("citizen mercenary") against its line ("A citizen-mercenary is here, waiting for a
  job."). Still no move_in/move_out markup from MUME (FIX.26's stopgap stands). The quiet prac filled the slots and
  the quiet stat went (d7cce115 works live).
  **Sorted 2026-10-04**: "You don't see a second rack." is now a refusal in MMapper (CharRefused, no-target, branch
  night-new-lines); the gate's refusal, the inn's three lines and the practice limit were read already; the night and
  the sunset come from MUME as GMCP Event.Sun, the greeting and the bow in MUME's `say` and `social` markup, so nothing
  to parse; the coach's arrival is room flavour, left. Open: the name in Room.Chars against the room line
  ("citizen mercenary" / "citizen-mercenary"), and the movement lines (FIX.26's stopgap reads them in the client;
  MMapper should).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed bundle / screen-check note; items re-filed where live
