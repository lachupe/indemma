---
id: "FIX.1310"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "medium"
verification: {"scenario": "With one empty slot a run starts only when MemAvailable less PLAYER_RESERVE_GB holds its measured charge", "measurement": "On the laptop the map-tier peaks in runs.log stay within the admitted charge"}
topic_plan: "self"
fast_check: "tests.test_slot_charge and tests.test_godot_slot pass"
deep_check: "After landing, one map-tier run on the GODOT_SLOTS=1 laptop: peaks in runs.log within the admitted charge"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
landed: "43dd80cfeb61 2026-12-22"
landed_work: "1565c3f21482"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1310 — The Godot slot counts Godots, not memory: one map-tier shared runner peaked at 8 GB against GODOT_SLOT_GB=4.5 and swapped out the player's game
## Goal and scope

Request: Laptop stabilization session, 2026-12-20, on the user's behalf after the user's game lagged (161 long frames,
waits on swapped-out memory) until its watchdog stopped it at 12:09: "the Godot slot counts Godots but not memory ... Root
cause, not a laptop special case: the slot should hold a run's measured peak, or the map runner its budget."
Outcome: a Godot run is admitted only where the memory it will use fits beside the player's reserve; one map-tier shared
runner can no longer push the player's game into swap on a machine with GODOT_SLOTS=1.
Depends on: none. Found while running FIX.1089's survey.
Constraints: tools/godot_slot.sh stays the one admission path (AGENTS.md Verify: never bypass slots); no per-machine special case.

Fact and owner: none new (tools/godot_slot.sh and machine.conf keys GODOT_SLOT_GB, PLAYER_RESERVE_GB).

## Acceptance

- A run whose measured peak (godot-slots/peaks.json) is above GODOT_SLOT_GB is admitted for its peak, not for one slot,
  with every slot empty too (admission was chosen over capping the runner, 2026-12-21).
- A charge the machine can never offer ends at once with 75 and names the peak; a charge a failed run raised falls again.
- Smaller commands may pass a run refused for memory, but not for ever while they keep the slots busy.
- With the player's game running, a map-tier test run leaves PLAYER_RESERVE_GB free.

## Validation

tests/test_slot_charge.py and tests/test_godot_slot.py (fake meminfo, scratch slot folder).
A map-tier run on a GODOT_SLOTS=1 machine: godot-slots/runs.log peaks stay within the admitted budget.

## Decisions and evidence

- godot-slots/runs.log on the laptop, 2026-12-20 11:28 to 12:09: six tests/shared_runner.gd@map runs from the FIX.1089
  survey, one at a time and each granted by tools/godot_slot.sh (no bypass), peaks 6551, 8143 and 8006 MB against
  GODOT_SLOT_GB=4.5; SHARED_RSS_CAP_MB was 9000, so the runner restarted only above 9 GB. 17 of 29 GB swap in use.

## Handoff / resume

Updated: 2026-12-20 CET
Commit: none
Implemented: nothing (filed, not started)
Validation: none
Next action: decide between admitting by measured peak and capping the shared runner at the slot's budget
Blockers / unverified: whether peaks.json already holds a per-test peak the slot could read

## Phase 2, 2026-12-21

Implemented on fix/1310-slot-memory-1221@9c9bac24fd, not gated. Ran: tests.test_slot_charge passes; tests.test_godot_slot has one failure, test_machine_export_resolves_every_key_with_its_default, which fails the same way on the unchanged base (SCRATCH scoping, 0bec167298). bake/needs.py: fresh. Waits for the test machine: quick_gate.sh --landing. Waits for landing: the laptop's map-tier run. Cost the user will meet: with the default 8 GB reserve a map run charged 10 GB needs 18 GB available, else it reports NOSLOT after GODOT_SLOT_WAIT.

## FIX.1339 on the same branch, 2026-12-21

Branch tip is now 27d564f09c. The one red test of test_godot_slot is fixed there by FIX.1339; the whole module exits 0 with an agent's environment and without. Waits for quick_gate.sh --landing, then the laptop's map-tier run after landing.

## Branch tip, 2026-12-21

Tip 41785ea947: test_beside_a_busy_slot_another_starts_only_into_free_memory failed once under load 27 on a 1 s window and now waits for the event. FIX.1339's tool change is taken back.

## Note 2026-12-21

REVIEW-4 hold fixed on fix/1310-slot-memory-1221b @ d231ce4975: a start refused for memory no slot run holds leaves the line; a package's own job ends with 75 after GODOT_SLOT_PACKAGE_MEM_WAIT (600 s). Unit tests pass; the gate, a repeat review and the laptop map run are not done.

## The user's answer 2026-12-22

Asked: on the laptop, keep 8 GB free for the game only while it runs, or always? The user: "2 only when play". So PLAYER_RESERVE_GB counts only while the player's game is running. The known cost was named to the user: a game started in the middle of a test can lag until that test ends. This replaces the adviser's 'always' (ADVICE.md).

## Decision 2026-12-22: the reserve only while the user plays

Built on fix/1310-slot-memory-1221b @ 4c9522d6ae. The user: "only when play". tools/lib/machine.sh player_reserve is the one answer (PLAYER_RESERVE_GB while player_playing, else 0); godot_slot.sh and the work slice's MemoryHigh use it. A charge is impossible only above MemTotal; one refused only for the running game waits (a package's own job still at most 600 s). The slice's limit follows the game at the next start, not at once. The bake pools keep their own 3 GB (bake/shared/pool_size.py RESERVE_MB), which is not the player's reserve. Replaces the acceptance line on PLAYER_RESERVE_GB for a game started in the middle of a test: it can lag until that test ends, which the user accepted. test_godot_slot, test_slot_charge, test_piece_runner and test_runner_reads exit 0. Not done: the gate and the laptop's map run.

## Note 2026-12-23

2026-12-23, Tools sweep laptop: fix/1310-slot-memory-1221b @ 4c9522d6ae holds nothing that main lacks. It landed squashed as 1d4f55d898 in 43dd80cfeb; merging the branch into main 5152721b2c changes no file. Nothing to land. The ticket still lacks its independent review with a named check, and the laptop's map-tier run.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
