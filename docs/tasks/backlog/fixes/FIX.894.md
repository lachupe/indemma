---
id: "FIX.894"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "c8b77b84b7c8 2026-12-04"
stage: "shots"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.894 — A test spewing output fills the gate's shared log without limit (24.8 GB) and shared_split.py reads it whole into memory (20.8 GB RSS)
## Goal and scope

2026-12-04, during package bake1204b: a gate's shared run (shared-1: shop_window, room_card, status_line, effects_strip,
trade_windows, overlay_source) hit an endless recursion in a test's HUD (TargetBar._notification writing a StyleBox on
NOTIFICATION_THEME_CHANGED, fixed on feat/theme-493-s3b). Each stack overflow printed a 1000-frame backtrace; the shared
log grew to 24.8 GB, and tests/shared_split.py (`Path(log_path).read_text().splitlines()`) read it whole: 20.8 GB RSS,
0 GB free on the test machine beside a bake; the Coordinator had the process killed (the 2026-12-01 OOM wedged the GPU
driver).

Fact and owner: how big a test run's log may grow and how it is read: the test runner (tools/quick_gate.sh, the shared
runner) and tests/shared_split.py.

## Acceptance

- A test run's output is capped (a byte limit per test or per shared run: past it, the run is stopped and named as
  runaway, its log truncated with a line saying so).
- shared_split.py streams the log line by line (no whole-file read); memory stays flat on any log size.
- A python test feeds shared_split a large synthetic log and checks it streams; a runner test checks the cap stops a
  spewing script.

## Handoff / resume

Updated: 2026-12-04 CET
Implemented (wide2/release-train): tests/shared_split.py reads the log line by line, writes each test's log as it comes
and keeps at most KEEP_BYTES (64 MB) of it, one line saying the rest is not kept; tests/run_all.sh pipes the shared run
through `head -c` at TEST_LOG_CAP_MB (512 MB), takes the runner's own exit code (PIPESTATUS) and, at the cap, appends a
line and fails the test it was in as RUNAWAY (exit 141). tests/test_shared_split.py: logs and results as before, a
spewing test kept to the cap and failed as RUNAWAY, and no whole-file read. Not done: the single-test path (one())
still writes its log uncapped (a single test is killed by its own timeout).
