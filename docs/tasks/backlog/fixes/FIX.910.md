---
id: "FIX.910"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.910 — Engine errors in a bug ticket keep unquoted user:// paths that name a character (IoQueue 'could not write %s')
## Goal and scope

ErrorRing (src/runtime/core/error_ring.gd, FEAT.505 slice 5b) blanks quoted values and redacts machine folders, but a
message that names a path without quotes keeps what is under user:// as it is. src/runtime/core/io_queue.gd:363 and :376
push_warning("IoQueue: could not write %s (%s)") with the full path, and a profile's files sit under a folder named after
the character; a bug ticket (ADR 0250) would then carry the character's name in `engine_errors`. Other unquoted values may
do the same (found by the second review of feat/505b-logger-ring, 2026-12-04).

Fact and owner: report.engine_errors (src/runtime/core/error_ring.gd).

## Acceptance

- An engine error naming a profile's file under user:// reaches the ring without the character's folder name: either the
  ring blanks the segment after user://profiles/ (as it does after a home folder), or the writers quote the path (then blanked).
- A test in tests/error_ring_smoke.gd raises such a warning and checks the entry.

## Validation

tests/error_ring_smoke.gd; tools/quick_gate.sh.

## Decisions and evidence

The character's name is already sent with every record (FindsShare's `character`), so this is about not doubling it in free
text, and about other values a path may hold. Decide which of the two fixes before starting.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: none
Implemented: nothing
Validation: none
Next action: list the push_error/push_warning sites that format a user:// path, pick the fix
Blockers / unverified: none
