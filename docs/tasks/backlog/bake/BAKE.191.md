---
id: "BAKE.191"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Check all Bake and PERF tickets, close landed ones,", "day": "2026-12-25", "source": "the user in the Bake maintenance session chat; landed as fde0dbe6e3 on main; no real trial has run yet", "recorded_by": "29a42101-26b3-5da6-908d-7615aaec9d97"}
closed: "2026-12-25"
---

# BAKE.191 — Before a bake branch is handed over, one command runs every step it wakes on a copy of the store
## Goal and scope

Request: filed by the Bake session on 2026-12-25 from package nb1225. The user, 2026-12-21: "right now landing some 10 tickets takes 4 hours."
Outcome: before the bake window, one command runs the steps a merge wakes on a copy of the real store and says which stop. Nothing is placed, pushed or kept
but the list. Excluded: a trial for each session or branch, pictures, the game's tests.
Depends on: BAKE.173 (bake/look_ahead.py), which already copies the store and runs steps in a sealed copy.
Constraints: ADR 0515; docs/manual/landing.md "No routine trial bakes (the user, 2026-12-06)". This ticket needs the user's word before it is used, see Decisions.

Fact and owner: none changes.

## Acceptance

- One command on a merged branch runs its woken steps, Python and Godot, on a copy of the landing's store, by the release's own runner.
- It writes nothing outside its own folder: the landing's store, data/world, the shared caches and GitHub stay as they are.
- A step that stops is named with its error; every later step that does not read its result still runs.
- After a mend it goes on from the mended step, not from the start.
- It waits for no bake and yields to one: a landing or release.sh --run stops it, as it stops the look-ahead today.
- It refuses by name where disk or memory is short (the copy takes 11 GB).

## Validation

tests/test_look_ahead.py's made-up runs, with a start that has no failed run. Deeper: the merge of the next window, its list compared with the stops of its bake.

## Decisions and evidence

- Measured, storage/packages/nb1225/steps.log: seven stops from 05:51 to 08:49. One in the preflight, two in the gate, four in the bake's steps (3, 5, 7s, 3).
  Only the four are this ticket's. The rehearsal on the made-up map had not shown them.
- The look-ahead started after one of the four only (7s). After steps 3 and 5 it said "not started: every later step reads what step 3 makes". So a trial
  meets such stops one after another too; the gain is that they come before the window, not inside it.
- On 2026-12-25 the rehearsal found step 8w's crash in the 13:00 merge; a trial on the real map was left out because arch was busy.
- Proposal (Bake session): a second way to start bake/look_ahead.py, with no failed run, from the first woken step; no new tool. tools/preview_bake.sh stays
  what it is, the one look at a place: it bakes on the worktree's own store, which is empty in a new worktree.
- OPEN, the user's: the rule of 2026-12-06 forbids routine trial bakes. Proposed exception: one trial for each bake window, on the finished merge, by the Bake
  session or Bake maintenance only.

## Handoff / resume

Updated: 2026-12-25 11:20 CET. Design written, nothing built. Next: the user's answer, then the second start in bake/look_ahead.py.

## Note 2026-12-25 14:20: the user's answer

Asked "may I run one trial bake per bake window, on the finished merge?", the user: "If we get a machine for that..." Taken as: yes, on a machine that is free for it; not on
arch beside a landing, and no machine is rented without the user's word. This is the exception to the rule of 2026-12-06; it goes into docs/manual/landing.md with the code.
- The machine must let bake steps run sealed (bwrap). The rented container refuses it (test_step_folders, 2026-12-25), so its trials run unsealed.
- nb1300 stopped in step 10 because that step read a file it had not declared (a58e01f9b8). Only a sealed trial shows such a stop.

## Note 2026-12-25 15:00: built, reviewed twice, handed over

tools/bake-191-trial-1225 @ 6da70eb825 (`python3 -m bake.look_ahead trial`), asked for landing as message bf64daa72841; needs no bake. No landing gate ran on it.
- First review HOLD: from a plain shell no step held (the release's hash seed was not set), and from another map folder 20 of 37 did not. Both mended.
  On the done.json of the failed run 20261225-134845: 0 steps held before, 25 after; the other 17 name data or declared inputs.
- Second review LAND. Its open point, steps that read the map by themselves (transform_edges.py, transform_rooms.py, transform_props.py), is no gap:
  Catalogue.read() takes rooms alone, and ingest stores every field of every room and exit (mapxml.raw_rooms()), so a changed map wakes them. Read, not run.
- Known: `--go-on` with another `--map`, or after a begin that broke late, runs more steps than it needs, never fewer.
- Still to prove: a real trial, its list compared with the stops of its bake. It waits for a free machine whose sandbox works. Unrun until then.

## Closed by the user, 2026-12-25

> Check all Bake and PERF tickets, close landed ones,

Source: the user in the Bake maintenance session chat; landed as fde0dbe6e3 on main; no real trial has run yet. Recorded by 29a42101-26b3-5da6-908d-7615aaec9d97.
