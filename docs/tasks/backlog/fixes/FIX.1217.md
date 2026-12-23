---
id: "FIX.1217"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "headless_gpu_run never claims user desktop X display :1"}
topic_plan: "self"
fast_check: "tests/test_headless_gpu_run.py"
deep_check: "none: off-screen display selection"
landed: "5189b94ba180 2026-12-20"
prove_by: "test_headless_gpu_display.py,test_headless_gpu_run.py"
implementers: ["agy-ca702afd"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_headless_gpu_run.py"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "5189b94ba180 2026-12-20", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1217 — headless_gpu_run: an off-screen run clashed on X display :1, the user's desktop display
## Goal and scope

Request: the user, 2026-12-17, on an off-screen lab capture that clashed with display `:1`: "Is cage running already? Because of that?" mume-b3 answered yes (another session's cage loading run held `:1`) and promised a ticket so off-screen runs never take `:1` again.
Outcome: an off-screen `tools/headless_gpu_run.sh` run never claims the X display the user's desktop uses (`:1` on the test machine, the desktop compositor's Xwayland). Its Godot runs on Wayland inside cage and needs no X display at all; an Xvfb run uses a display number nobody's desktop holds.
Depends on: none
Constraints: AGENTS.md Verify (SCREEN ask: nothing on the user's screen; never bypass slots or another session's lock); FIX.958 (the display choice lives in headless_gpu_run.sh only). No per-machine display number in prose or code: if a number is needed it is a `machine.conf` key.

Fact and owner: the off-screen display choice, `tools/headless_gpu_run.sh` (check `tools/facts.py who tools/headless_gpu_run.sh`; "new: off-screen display" adds the row if none).

## Acceptance

- With the user's desktop running (its Xwayland on `:1`), a cage run of `tools/headless_gpu_run.sh` starts no X server on `:1` and leaves the X lock file and socket of `:1` untouched while it runs.
- A second off-screen run started during a cage run (cage or Xvfb, `--xvfb-number` absent) still finds a display and neither run touches `:1`. Two `xvfb-run -a` runs racing each other for one number is out of scope.
- Out of scope: other scripts that call `xvfb-run -a` directly (batch_captures.sh, export_bench.sh, release/build.sh); `-a` counts down from 99 and is not the suspect.
- One existing capture, rerun after the fix, matches its picture from before the fix by a pixel diff under 1 %.

## Validation

- `tests/test_headless_gpu_run.py`

Reproduce: on the test machine, start a cage run (`tools/headless_gpu_run.sh --display=cage ...`) and list the X sockets and lock files during the run; then start a second off-screen run with Xvfb and no `--xvfb-number`. On 2026-12-17 the lab capture only went through with `--display=xvfb --xvfb-number=97`.
Checks: today cage and wlroots choose the Xwayland display inside cage, so there is nothing to unit-test yet. The fix first makes the choice explicit in headless_gpu_run.sh (Xwayland off, or a machine.conf display key); then a test of that choice asserts the rule (never the desktop's display), not the script's wording; plus one real cage capture.

Named checks: a new test: test_headless_gpu_display.py (to be written by the fix: headless_gpu_run.sh never chooses the desktop's display :1, and two concurrent runs find distinct displays).

## Decisions and evidence

- Seen 2026-12-17 by mume-b3: while another session's cage loading run was going, the lab capture's display clashed on `:1`; `--display=xvfb --xvfb-number=97` avoided it. Which process took `:1` first (cage's Xwayland or the desktop's) was not traced; the fix starts by tracing it.
- Proposal (mume-b3, not decided): run cage without Xwayland (the Godot inside uses `--display-driver wayland`), whether this cage build can run without Xwayland is unverified; if it cannot, give its Xwayland a display from a machine.conf key.

## Handoff / resume

Updated: 2026-12-17 Europe
Commit: none
Implemented: nothing yet
Validation: none
Next action: trace which process holds `:1` during a cage run, then fix the display choice in headless_gpu_run.sh
Blockers / unverified: the exact clash is not yet traced

## Refresh 2026-12-22

Landed 2026-12-20: 5189b94ba1 (headless_gpu_run stays off the desktop's X display). The handoff above ("nothing yet") is older than the landing. Test-only. Reviewed before landing (the record did not say so): PASS (status board, 2026-12-20). Open: the named check (tests/test_headless_gpu_run.py).

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_headless_gpu_run.py
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
