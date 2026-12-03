---
id: "FIX.827"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.827 — Tests and bakes never swap the player's game: one work slice, slots from free memory, lower priority while the user plays
## Goal and scope

2026-12-03: the user's game swapped to death on the test machine beside a bake and test Godots (Fable's analysis:
`<storage>/fable-1203-crash/ANALYSIS.md`, sections 4 and 6, step 2). The player's game is the protected process: tests,
gates and bakes yield memory, CPU and disk to it, never the other way round.

Found (the analysis, checked in tools/godot_slot.sh on main):
- godot_slot.sh effective() counts slots as MemTotal / GODOT_SLOT_GB (3 on the test machine): the whole RAM, as if no game,
  no bake and no desktop held any. mem_ok asks MemAvailable >= 6 GB only at a start and is blind to swap in use.
- NICE is 0: tests run at the game's own priority. choom +500 matters only at an OOM kill, never reached with 30 GB of swap.
- Bakes start through tools/job.sh and tools/land.sh, outside the slots' memory count.

Owned paths: tools/godot_slot.sh, tools/job.sh, tools/machine.sh (keys), the machine.conf template, docs/setup.md and the
manual's machine page. Fact and owner: new `machine.work_limits` (how much of the machine tests and bakes may take, and
when), owner tools/godot_slot.sh.

## Acceptance

- One systemd user slice for all work: godot_slot.sh's exec and job.sh's start run their commands under
  `systemd-run --user --scope --slice=indemma-work.slice`; the slice has MemoryHigh = MemTotal - PLAYER_RESERVE_GB,
  CPUWeight and IOWeight below the desktop's (machine.conf keys; a machine without user delegation runs as today and says so once).
- Slots from what is free: (MemAvailable - PLAYER_RESERVE_GB) / GODOT_SLOT_GB at each start, a running bake's memory counted, no
  new start while /proc/pressure/memory `some avg10` is over a machine.conf threshold.
- While the user's game runs (a non-headless Godot of the main checkout, or the game's running marker once it exists): slots and
  bakes at PLAYER_NICE and idle I/O class (machine.conf; nice is never hard-coded).
- The new keys documented (docs/setup.md, the manual's machine page) and shown by `tools/machine.sh --show`.
- A check (Python, no Godot): the slot count from a fake meminfo and pressure file; the slice line in the exec; no hard-coded nice.

## Validation

tests/test_godot_slot*.py (or a new one) on fake /proc files; one live run on the test machine with the slice shown in
`systemctl --user status indemma-work.slice`. No live test with the user's character.

## Decisions and evidence

Price (2026-12-03): one session (Opus), no worker, about 2.5-3 h: slice and exec lines 1 h, free-memory and pressure count 1 h,
player-running priority and docs 0.5-1 h. Open for the coordinator: whether a landing bake waits while the user plays
(the analysis' step 7, a rule for AGENTS.md "Machines" that needs the user's yes).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
