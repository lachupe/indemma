---
id: "FIX.901"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.901 — Gate slot rules A, B, C (Fable test-startup)
## Goal and scope

The gates wait about 83% of their time for Godot slots (Fable's test-startup review, <storage>/coordinator/FABLE-test-startup.md, sections 1 and 5 and
the recommendation). The user: "Do as fable said." Three small tool changes, no game code:

- A. The load gate as a machine key. `GODOT_SLOT_LOAD` (default 12 in tools/godot_slot.sh, line about 104) becomes a `machine.conf` key
  (`tools/machine.sh --show`), raised on the test machine (24, or off; the work slice's CPU weight and PLAYER_NICE already protect the user's game).
  The 12 was the laptop's heat guard, which keeps its value there. Saves 1.5 to 3.5 min per gate (load over 12 held 41% of head-of-queue waits).
  Risk: tests run slower beside a bake (a 600 s timeout could trip on the longest) and the bake loses 10-20% while tests run.
- B. Record peak memory per test run (VmHWM) in runs.log, then charge headless tests their measured size (likely 4-5 GB) instead of 8 GB; captures
  stay at 8 and serial. 3 slots become 5-6. Saves 1 to 3 min. Measure first; the pressure gate and the MemoryHigh slice stay as backstops.
- C. Package reserve sized to the machine: `GODOT_SLOT_PACKAGE_RESERVE` is 2 (chosen with 6 slots); of 3 it leaves 1 slot to every other session
  for the whole package, bake included. Set it to 1 (or only while the package's own jobs queue; that rule exists). Saves 1 to 2.5 min. Risk: a
  package's own gate may wait a little behind others' tests.

Owned paths: tools/godot_slot.sh, machine.conf keys and their docs (docs/manual), the runs.log writer.

Fact and owner: the slot limits live in machine.conf (AGENTS.md principle 7); check `tools/facts.py who GODOT_SLOT_LOAD` for a registry row and keep one owner.

## Acceptance

- A: `GODOT_SLOT_LOAD` read from machine.conf with a per-machine value; the test machine's is raised; no hard-coded 12 left in the script or docs.
- B: every test Godot run logs its peak memory in runs.log; headless tests are charged their measured size, captures stay at 8 GB and serial; a
  stated safety margin; the memory pressure gate still works.
- C: package reserve is 1 on the test machine (machine key or computed from the slot count), documented.
- Proof (rule R3: a landing-tool / pipeline change lands alone): wait-reason shares and head-of-queue minutes before and after, from runs.log and the
  gate logs over a comparable day, plus one parallel gate pair run showing no memory pressure kill.

## Validation

tools/quick_gate.sh on the branch; the godot_slot tests (python3 -m unittest on the slot tests); a measured gate pair run; check peak memory
(VmHWM) stays under the machine's limit with the new slot counts. Do not run a heavy job while a bake or package runs. NO SLOT is incomplete,
never a pass.

## Decisions and evidence

From the Fable review (2026-12-04): a gate's test Godots waited 371 h and ran 75 h in six days; head-of-queue reasons: load over 12 41%, slots full 27%,
package reserve 27%, memory beside the player's 8 GB 5%. Recommendation: do A, B's measurement and C now, then D (map tests in shared Godots) if gates
still queue; schedule no PERF ticket for the sake of test speed. Not checked: real peak memory of headless test Godots (B's first step) and how much
slower tests run beside an all-cores bake (A's risk); both need a run, which was not allowed during bake1204. Rules never-wedge: 2026-11-07 and
2026-12-01 OOMs came from parallel captures; keep captures serial.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: A and C (one-line key changes), then B's measurement; one branch, lands alone with a before/after proof
Blockers / unverified: peak memory of headless test Godots unmeasured

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: tools/godot_slot.sh:99 machine_resolve GODOT_SLOT_LOAD (rule A done); B,C unchecked
