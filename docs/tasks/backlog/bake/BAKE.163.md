---
id: "BAKE.163"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a module rewritten between import and first run makes its result again"}
topic_plan: "self"
fast_check: "tests/test_code_ran.py"
deep_check: "rehearsal bake"
implementers: ["Bake Improvements", "ff77d8ed-d1ad-58d4-92e5-1f90847e2494"]
landed: "a23328f34ddf 2026-12-30"
landed_work: "a23328f34ddf"
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.163 — A source file saved while a bake runs is recorded with its new sum although the old code made the result
## Goal and scope

Request: the independent review of BAKE.156 on 2026-12-22 (finding M1), under the user's order for the bake: "Then check ITSELF what really changed from the LAST bake." The Bake session's rule for it: "A stale height is worse than a cold bake."
Outcome: a kept result whose code file was changed after the process loaded it is never read back as if the new code had made it.
Depends on: none. Older than BAKE.156, and true of every kept result of the bake, not of the height windows alone.
Constraints: rules 2.1 and 4.1 of `docs/contracts/bake-rules.md`.

Fact and owner: none changes.

## Acceptance

- A source file saved between its import and its first run inside a record is marked changed in that record, so the result is made again by the next bake.
- A file that does not change costs nothing more than today, and no step wakes because of this ticket.

## Validation

Fast: `tests/test_code_ran.py`, a module imported, then rewritten, then run inside a record: the next run makes the result again. Deeper: the rehearsal bake.

## Decisions and evidence

Found and confirmed by reading, at 5237fe4aff. Never seen happening.

- `bake/shared/code_ran.py` `_held()` takes a file's stamp when the file joins the record, that is at its first run there. The code in memory is the one of the import, minutes earlier.
- So: a bake starts and imports a module, somebody saves another version of it, then a step runs it. The record holds the sum of the new text. The next bake finds that sum equal and reads the old code's result back.
- An edit after the file joined is seen already (CHANGED). Data files are safe: their sum is taken at the reading.
- It needs an edit of the checkout that bakes, while it bakes. A landing bakes in a folder nobody edits; a trial in a working checkout is the likely case.
- Proposal of the review: in `_held()`, a file changed after the process began counts as CHANGED. code_ran.py is runner code, so no step wakes.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: a worker, any time; independent of the open bake branches
Blockers / unverified: none

## State 2026-12-30

Already fixed on main's side of the joined branch by 63361637be and a23328f34d; the two tests in tests/test_code_ran.py fail without them (builder and independent review). Left: about 15 ms in which bake/__init__.py and bake/shared/__init__.py load before code_ran stamps them. A rule by the start of the process was not built: a checkout or a copy just before the start would count as a change.

## Correction 2026-12-30

Both commits are on perf/bake-241-1230 only, not on main yet: this ticket closes when that branch has landed.

## Closing reason 2026-12-31

On main: 63361637be and a23328f34d. A window of about 15 ms at the start of a run is left.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
