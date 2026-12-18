---
id: "PERF.152"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "frames.jsonl of a headless run has the core header, the core in long frames, the minute's samples; core_meter_smoke prints a sample under 0.05 ms"}
topic_plan: "self"
fast_check: "core_meter_smoke"
deep_check: "headless game run on the test machine: header, core in long frames, minute samples"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
landed: "d6f29f40bbc9 2026-12-18"
checked: {"measurement": {"condition": "frames.jsonl of a headless run has the core header, the core in long frames, the minute's samples; core_meter_smoke prints a sample under 0.05 ms", "landed": "d6f29f40bbc9 2026-12-18", "evidence": "Read back: <storage>/tmp/indemma-tests-1897803/core_meter_smoke.log (after the fix commit): 17 checks passed, one core sample takes 32.6 usec (under 0.05 ms). Headless run <storage>/perf/loadtest-1218/state-q1218-full/.../logs/frames.jsonl (2026-12-18 13:43): header line {core_kinds unknown, core_sampled true, p/e counts 0}, long-frame line carries core 9 and core_kind unknown, minute line has core_samples 60 and cores_seen 0-11."}}
stage: "live"
branch: "perf/core-log-1218"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare PERF.152"
---

# PERF.152 — Log which CPU core the main thread runs on, and whether it is a P or an E core
## Goal and scope

Request: the user, 2026-12-18, about the edit machine (Intel Arrow Lake, P and E cores; Godot sets no affinity), answering the
proposal to (1) log which core the main thread runs on and (2) make a pinned run: "Yes, please, add both". This ticket is (1); the
pinned run (taskset) is done by the edit machine's run session, not here.
Outcome: the frame log (user://logs/frames.jsonl, its one owner FrameBudget, src/runtime/core/frame_budget.gd) says which core the
main thread runs on and whether it is a P or an E core. Sampled once a second on the main thread from field 39 ("processor") of
/proc/thread-self/stat, Linux only; core kinds from /sys/devices/cpu_core/cpus (P) and /sys/devices/cpu_atom/cpus (E) when both are
present, else "unknown". Nothing is sampled on other systems. Excluded: setting affinity.
Depends on: none.
Constraints: ADR 0140 (no bake); tests guard rules, not this machine's state (AGENTS.md principle 2); a timing check only warns.

Fact and owner: none (a measurement in the log; the log's owner is src/runtime/core/frame_budget.gd, the sampling
src/runtime/core/core_meter.gd).

## Acceptance

- When the budget starts watching, frames.jsonl gets one header line: {"header": true, "core_kinds": "known"|"unknown",
  "p_cores", "e_cores", "p_count", "e_count", "core_sampled"}.
- Each long-frame line carries "core" and "core_kind" (the last sample) on Linux.
- Each minute line carries "core_samples", "cores_seen" and, where the kinds are known, "core_p_share" and "core_e_share".
- A sample costs under 0.05 ms (measured by the smoke; a warning above it, not a failure); at most one sample a second.
- Off Linux, or where the stat file cannot be read, no core fields and no error.

## Validation

Fast: core_meter_smoke (the stat line's field 39 past a name with spaces and parentheses, the cpu list formats "0-5", "0,2-3,8",
broken lists, the P/E shares, the once-a-second rule on a fixture file; prints the per-sample cost). frame_budget_smoke (the header
line on watch). Deeper: a headless run of the game on the test machine shows the header, the core in long frames and the minute's
samples; on the edit machine the user's next play shows the P/E share. Route: test-only proof (tools change in the game's log).

## Decisions and evidence

- The stat file is reopened for each sample: a kept file with seek(0) read the old line again (stdio keeps its buffer within the
  file), so the second sample on a rewritten fixture was stale.
- Cost on the test machine (12 cores, no hybrid kinds): 18-33 usec a sample headless, once a second.
- Sample from a headless run on the test machine, 2026-12-18: header
  {"core_kinds":"unknown","core_sampled":true,"e_cores":[],"e_count":0,"header":true,"p_cores":[],"p_count":0,...}; minute
  "core_samples":60,"cores_seen":[0,1,...,11]; long frames "core":5,"core_kind":"unknown".

## Handoff / resume

Updated: 2026-12-18 CET
Commit: branch perf/core-log-1218
Implemented: CoreMeter (src/runtime/core/core_meter.gd), wired into FrameBudget's watch, close_frame and long-frame line
Validation: core_meter_smoke, frame_budget_smoke pass on the test machine
Next action: the edit machine's play reads the P/E share in frames.jsonl
Blockers / unverified: no hybrid machine tried yet (the test machine has no cpu_core/cpu_atom)
