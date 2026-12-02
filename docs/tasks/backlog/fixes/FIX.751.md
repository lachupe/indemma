---
id: "FIX.751"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "UI Fixes (arch)"
stage: "user"
stage_note: "no room to photograph; tests/code on main, nothing to look at: tick Done (shots-no-room-verdicts-1201)"
proven: "2ee3a12a30ec 2026-12-02 auto_gate_smoke,hud_lower_right_smoke,input_routing_smoke,log_off_smoke,quiet_looks_smoke"
---

# FIX.751 — quiet_looks_smoke red on main: its automatic commands wait on FIX.714's quiet gate that the smoke never lets pass
## Goal and scope

tests/quiet_looks_smoke.gd fails on main 0fe34d9a9 with 17 checks, all of one kind: nothing automatic is sent at all
("the level check went as a quiet read: []", the skills' `prac`, `stat`, the inventory poll, the shop's list, the guild
and trophies windows, the log off offer). First bad commit: 99de4ca04 (FIX.714, one gate for every automatic command:
no fight, a known room, five quiet seconds), found by reading, not by a run at its parent. FIX.714 updated its own
auto_gate_smoke but not this one; this smoke never moves the gate's clock past the quiet seconds and has no MUME prompts
to answer commands. FIX.741 (log_off_smoke) and FIX.743 (input_routing_smoke) met the same thing. Found by the
coordinator (Release, 2026-11-30 22:45); it blocks the Release 5d hand-over.

## Acceptance

- The smoke's automatic commands get past the gate as in play after the quiet seconds; every check passes.
- The gate itself stays covered by tests/auto_gate_smoke.gd.

## Validation

`./run.sh --headless --script tests/quiet_looks_smoke.gd`; quick_gate with hud_lower_right_smoke quiet_looks_smoke.

## Decisions and evidence

- UI Fixes (arch), 2026-12-01, the user asleep: fix the test, not the gate. The gate is FIX.714's decision. As in
  FIX.743, every command counts as answered; unlike there, the gate's clock moves ten seconds on every read instead of a
  quiet() call before each of the smoke's dozen senders: this smoke checks who sends what and how it is labelled, not
  the gate.
- Two more things FIX.714 changed on purpose, which the smoke now follows: the room's people must be known again once
  in the game (the smoke feeds an empty Room.Chars), and a held read writes its Log line when it goes, not when it waits
  (the smoke checks prac and stat say nothing while waiting, then answers each read out and checks their lines).

## Handoff / resume

Updated: 2026-12-01 CET
Commit: branch fix/main-reds-1201 (with FIX.750)
Implemented: tests/quiet_looks_smoke.gd: a moving gate clock and answered_source; the room's people fed; answer_out()
  answers the read out so the owed ones go and say themselves
Validation: see the branch's hand-over line
Next action: land with FIX.750, NO BAKE
Blockers / unverified: the first bad commit is from reading the diff, not a bisect run
