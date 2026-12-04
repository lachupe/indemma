---
id: "FIX.894"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Coordinator"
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
