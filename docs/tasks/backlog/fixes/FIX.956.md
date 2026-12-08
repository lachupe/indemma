---
id: "FIX.956"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "tools"
renamed_from: []
owner: "unassigned"
landed: "24e67960c8c4 2026-12-06"
asked_user: "2026-12-08 24e67960c8c4 b1d6ece875091cbd the user decided 2026-12-08 evening: \"I can refresh the page, no need to wait for pictures.\""
stage: "user"
---

# FIX.956 — headless_gpu_run: cage's headless output paces at 60 Hz, so off-screen frame times floor at 16 ms
## Goal and scope

Off-screen runs through `tools/headless_gpu_run.sh --display=cage` (the default since cage and wlr-randr were installed on the test machine, 2026-12-06) pace at 60 Hz: frames sit at 16.0 ms although GPU time is 6.2 ms and renderer CPU 0.8 ms (the Coordinator's Blue Mountains cage check, 2026-12-06). Godot already runs with `--disable-vsync`; the pace comes from the headless output's mode, which `inner.sh` sets with `wlr-randr --custom-mode WxH` and no refresh, so wlroots' default 60 Hz frame clock throttles presents.

Owned path: `tools/headless_gpu_run.sh` (the mode line in `inner.sh`).

Fact and owner: none decides a rendering result; a tool setting of the capture harness.

## Acceptance

- The headless output gets a high refresh (`--custom-mode WxH@RHz`), so a run's frame times fall below 16 ms when GPU and CPU allow.
- The probe's logged window and viewport size stay exactly `--size` (the deco rows unchanged).
- Before/after timing pairs from before the fix are not mixed with ones after it (the run log records the mode).

## Validation

One `render_probe` run under cage on the test machine before and after the change, frame times compared; `tools/quick_gate.sh`.

## Decisions and evidence

Requested by the Coordinator, 2026-12-06 (the cage check: Xvfb's floor 44.9 ms gone, cage 16.0 ms at 60 Hz).

Measured 2026-12-06 on the test machine (NVIDIA, Forward+, a box and a camera, 600 frames after 60, `--display=cage`; probe and runs in `<storage>/fix956/`). Under cage Godot reports vsync 1 even with `--disable-vsync`: presents wait for the headless output's frame clock, so the mean frame is the output's period:

| output refresh | mean frame |
|---|---|
| 60 Hz | 16.02 ms |
| 240 Hz | 4.01 ms |
| 1000 Hz | 1.01 ms |

1000 Hz is chosen: a real scene's frame is then its own work rounded up to at most 1 ms. Note: `--gpu=auto` on the NVIDIA desktop runs under Xvfb (meta.txt "display xvfb"); cage is used only with `--display=cage`.

## Handoff / resume

Updated: 2026-12-06
Commit: this branch
Implemented: the headless output's custom mode carries @1000Hz
Validation: the refresh table above; quick_gate
Next action: none
Blockers / unverified: none

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture: the words are the off-screen harness's frame pacing (cage output at 60 Hz flooring frame times at 16 ms); no room and no picture
Missing view: no room view answers it: prove by a cage run of tools/headless_gpu_run.sh showing frame times below 16 ms when GPU time is ~6 ms
