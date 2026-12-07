---
id: "FIX.910"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a38f607ee450 2026-12-07"
stage: "shots"
stage_note: "landed 2026-12-07; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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

Updated: 2026-12-07 CET (arch worker)
Commit: branch fix/ring-profile-folder
Implemented: the first of the two fixes. The ring blanks the folder after user://profiles/ (and after
user://profiles/.deleted/, either slash) to ~, as it does after a home folder (ErrorRing.PROFILE_MARKERS in redact()). Any
writer is covered, quoted or not, so no push_warning site has to change; IoQueue's `could not write %s` stays as it is.
Validation: tests/error_ring_smoke.gd raises three warnings naming a made-up character's profile files (IoQueue's message, a
deleted profile's folder, a Windows-slashed path). Each entry must keep its .json file and not name the character. With
the old ring all three fail ("user://profiles/samwise/profile.json"); with the new one the smoke passes (arch, 6 s).
Next action: land.
Blockers / unverified: none.
