---
id: "FIX.181"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.181"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.181 — exit_teardown_smoke red when tests run in parallel: startup.jsonl read while another Godot appends to it
## Goal and scope

In the full map tier on main 961b9c1a4 (aza desktop, `tests/run_all.sh --jobs=6`), `tests/exit_teardown_smoke.gd`
failed only because of one plain engine error that is not its own:

```
ERROR: Parse JSON failed. Error at line 0: Expected 'EOF'
FAILED: the land loaded and drawn: no engine error (1: Parse JSON failed. Error at line 0: Expected 'EOF')
```

Rerun alone it is green. The error comes from `StartupMonitor.typical_ms()` (src/runtime/core/startup_monitor.gd, the
`JSON.parse_string(line)` loop over `user://logs/startup.jsonl`): every test Godot run through `run.sh` shares one
test `user://` (`~/.local/share/mume3d-tests`), so a test reads the log while another Godot is appending to it and
meets a half-written or run-together line. The same ERROR line is in a dozen of that run's other map-test logs
(harmless there: a plain ERROR fails no test). Afterwards the file holds 3498 lines, none broken, so it is a read
race, not a corrupt file. Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/exit_teardown_smoke.log` (red) and
`/home/aza/mume/storage/tiers-961b9c1a4/rerun/exit_teardown_smoke.log` (green alone).

## Acceptance

- A line of startup.jsonl that does not parse is skipped without an engine ERROR (JSON.new().parse() and its error
  code instead of JSON.parse_string()), or each test Godot gets its own startup log; exit_teardown_smoke keeps
  counting every other engine error.

## Validation

`tools/quick_gate.sh exit_teardown_smoke`; a map tier with `--jobs=6` without the ERROR line in any log.

## Decisions and evidence

Found by mume-da, 2026-10-14, filed with the map tier reds (mume-da/tier-reds).

**Fixed (2026-10-14, mume-da/reds-expect): a real bug.** `StartupMonitor.typical_ms()` parses each line with one `JSON` instance and its error code (`json.parse(line) != OK` skips it), so a half-written or run-together line logs no engine ERROR; whole lines are read as before. tests/startup_monitor_smoke.gd's check_typical() adds both kinds of broken line and wants the same median and no engine error (red on the old code: 2 errors).

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 7532f272e on mume-da/reds-expect (from origin/main 64dd9ba9b)
Implemented: src/runtime/core/startup_monitor.gd typical_ms(); tests/startup_monitor_smoke.gd check_typical()
Validation: startup_monitor_smoke ok (1610 checks; red with the old typical_ms()); exit_teardown_smoke ok alone (11 checks), adra.xml; not rerun in a --jobs=6 tier; `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/exit_teardown_smoke.gd -- --map=/home/aza/mume/adra.xml`; tools/quick_gate.sh at handoff (the branch's report)
Next action: none; the integrator lands mume-da/reds-expect
Blockers / unverified: the map here is /home/aza/mume/adra.xml (md5 879e3bd8...), not the ThinkPad's
