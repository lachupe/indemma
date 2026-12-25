---
id: "FIX.916"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Sonnet worker of the Bugfixing session"]
landed: "5766f654bf30 2026-12-24"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "f924287deb", "verdict": "land", "check": ["test_statement_intent.py"], "remaining": "after the next bake: a count band for deck_end_sides", "source": "<storage>/topics/bugfixing-1223/review-916.md; review started by the Bugfixing session", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "5766f654bf30 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.916 — Deck ends: settle.deck_ends() rule read back from the final floors as a story guarantee; unmet list reported; bank's other sides checked
Area: bake heights (`bake/settle.py` deck_ends(), `bake/verify.py` guarantee_faults(), `bake/story.py` guarantees)
Depends on: FIX.798 (step 5 landed in wide5/ui-fixes d7757cbf2)
Owner: unassigned
Branch / worktree: text/deck-ends-check (this record only)

## Goal and scope

Follow-up of FIX.798 step 5, from the Fable fix review of 2026-12-05 (storage `coordinator/FABLE-REVIEW-fixes-1205.md` section 4,
"New paths" 1-2; verdict SOUND WITH FOLLOW-UP). `settle.deck_ends()` (settle.py:301) moves an open-land bank to within STEP_MAX of its
deck after the decks stand (`surface[bank] = now`). Three gaps:
(a) later fine_stage passes (keep_statements, water floors, rim_decks) may move the bank or the deck again, and nothing reads the rule
    back from the final floors (FIX.798's own handoff says the read-back "is still to write");
(b) the moved bank's other sides are not looked at: a bank raised several units can stand a cliff over the field behind it;
(c) `deck_ends_unmet` (a built bank, a deathtrap, two decks apart) is returned by settle_surface() and read by nobody: a listed failure
    that reaches no log.
No new check: the rule becomes one more kind in the read-back that exists (story.guarantees in heights.json, read by
bake/verify.py guarantee_faults() from the final floors, FIX.798 "The floors' read-back").
Also: two functions named `deck_ends` for two facts (`bake/deck_ends.py` deck end lines for doors; `bake/settle.py` bank heights):
rename the settle one (e.g. `bank_steps()`), so `tools/facts.py who` does not mislead.

Fact and owner: `room.floor` (owner bake/story.py, FIX.798); the deck-end statement is one of its guarantees.

## Acceptance

- Every deck end within STEP_MAX of its bank, checked on the FINAL floors as a guarantee kind of guarantee_faults(); a broken one is
  listed by the bake's verify like the other kinds.
- The bank's other level sides in the same guarantee (no new cliff of more than the step behind a raised bank, unless a statement
  or a drawn cliff asks for it).
- `deck_ends_unmet` written to the bake's report (the verify list), or the key removed; a facts.json reader that reads it.
- One name per fact (the settle function renamed).
- A rule test on made rooms: a later pass that moves the bank makes the read-back list it.

## Validation

Rule test above; tools/quick_gate.sh; the next bake's verify shows the deck-end kind with its held/broken counts.

Named checks: a new test: test_deck_ends_guarantee.py (to be written by the fix: every deck end lies within STEP_MAX of its bank on the final floors, listed by the verify as a guarantee kind).

## Decisions and evidence

- 2026-12-05, coordinator: follow-up ticket for the review's section 4. Bearing on the bake model: a pass that rewrites a floor
  after the solve and is not read back is the same shape as the story's trial passes (storage `bake-model/PROOF.md`, the
  fixed-point question): option 3 there (carve and seat as constraints inside the solve) would make deck ends a constraint, not a
  later rewrite. Until that is decided, the read-back is the guard.
- Not in this ticket (FIX.798's owner): the half-switched `anywhere`/`taken` cells (room_heights.py:579, :750) and the two roundings
  (drawn_at() half up vs cells_of() half to even), review section 4 root cause and new paths 3.

## Duplicate check (2026-12-16)

Parts (a) and (c) were built under FIX.798/FIX.800 on branch fix/stab-798-800-1216 (905601746a, queued in package bake1216b):
settle.deck_banks() pairs every deck with its bank, heights.json carries `deck_ends` {pairs, unmet}, and the release verify
(bake/verification/checks.py verify_deck_ends) reads every pair back from the final floors (rule `deck_ends_record`, counting
row `deck_ends`). Still open here: (b) the bank's other sides, and renaming settle's deck_ends() apart from bake/deck_ends.py.
When that branch lands, this ticket keeps (b) and the rename only.

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing yet
Validation: none
Next action: add the deck-end kind to story.guarantees and guarantee_faults(), with the rule test first
Blockers / unverified: whether the user is fine with banks rising under low ford bridges (the review's test note; visible on every one)

## State 2026-12-17 (old bugs batch 20)

(a) and (c) are on main (settle.deck_banks(), heights.json `deck_ends` {pairs, unmet}, bake/verification/checks.py verify_deck_ends,
rule deck_ends_record). Still open: (b) the bank's other level sides, and renaming bake/land/settle.py deck_ends() apart from
bake/planes/deck_ends.py. Waiting on purpose: branch fix/462-unheld-deck-clearance-1217 (c022637c39, FIX.462, in package bake1217y)
rewrites settle_surface() around the deck_ends() call and adds checks in bake/verification/checks.py; the rename and (b) start after it
lands, on its settle.py.

## Refresh 2026-12-22

The wait is over: FIX.462 (decks close over the water) landed as 22f90e8e69, 2026-12-17, not verified yet. Left of this ticket: (b), the bank's other level sides, and the new name for `deck_ends()` in bake/land/settle.py. (a) and (c) are on main.

## Independent review 2026-12-24 · f924287deb · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: f924287deb
- verdict: land
- check: test_statement_intent.py
- remaining: after the next bake: a count band for deck_end_sides
- source: <storage>/topics/bugfixing-1223/review-916.md; review started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
