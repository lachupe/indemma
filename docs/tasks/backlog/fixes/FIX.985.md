---
id: "FIX.985"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "154a38184547 2026-12-07"
stage: "shots"
stage_note: "landed 2026-12-07; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.985 — A capture Godot outlives its slot: godot_slot's timeout stops headless_gpu_run.sh, not the Godot it started in its own session
## Goal and scope

`tools/headless_gpu_run.sh` starts Godot with `setsid` (a session of its own). `tools/godot_slot.sh` caps a light job at
900 s (`GODOT_SLOT_TIMEOUT_MAX`) with `timeout -k 30`, which stops the runner script only: the runner's one trap killed its
GPU sampler, never the Godot. Seen 2026-12-07: `verify_tickets.py capture` of 184 views (verify_capture.sh asks 8520 s)
reported rc=124 and "47 of 184" at 14:15, and its Godot (`timeout 8520 ... cage ... Godot`, 10.7 GB RSS) went on taking
pictures outside any slot; the slot was free again, so a second Godot could start beside it (the 11-07 and 12-01 OOM
wedges). Owned path: `tools/headless_gpu_run.sh`.

Fact and owner: none (a tool's process handling; no data fact).

## Acceptance

- Stopping the runner (TERM, INT, HUP: godot_slot's timeout, a kill of the job) ends the Godot's whole session within
  about 3 s (TERM, then KILL), the same steps the hang-after-done path already used (now one function, `stop_runner`).

## Validation

`python3 -m unittest tests.test_godot_slot.GpuRunStopsItsGodot`: a stub Godot (`--display=window`, `--godot=`) started by
the runner; the runner gets SIGTERM; the stub must be gone. Fails on the old runner ("the Godot outlived its stopped
runner"), passes with the fix. tools/quick_gate.sh.

## Decisions and evidence

- Not changed here, for the coordinator: with the Godot now stopped at the cap, a capture of more views than about
  (900 - 240) / 20 s fits (about 30 at the 19-20 s a view measured today) ends at 900 s with the rest missing, as the
  first run did. Options: (a) verify_tickets capture splits its views into runs that fit the cap (one boot each, about
  2-4 min); (b) captures run with `GODOT_SLOT_UNCAPPED=1` (a package's step then waits behind them, the reason for the cap);
  (c) callers pass `--max-views` / fewer tickets per run. Recommended (a).

## Handoff / resume

Updated: 2026-12-07 CET
Commit: branch fix/gpu-run-stops-godot
Implemented: stop_runner + trap TERM INT HUP in tools/headless_gpu_run.sh; the test.
Validation: the new test fails on the old runner, passes on the new; gate below.
Next action: land; then the coordinator picks the capture-length option.
Blockers / unverified: no real capture run cut by the cap yet with the fix (the running capture is on the old runner).
