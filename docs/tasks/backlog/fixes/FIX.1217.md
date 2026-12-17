---
id: "FIX.1217"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1217 — headless_gpu_run: cage's Xwayland takes X display :1, the user's desktop display
## Goal and scope

Request: the user, 2026-12-17, on an off-screen lab capture that clashed with display `:1`: "Is cage running already? Because of that?" mume-b3 answered yes (another session's cage loading run held `:1`) and promised a ticket so off-screen runs never take `:1` again.
Outcome: an off-screen `tools/headless_gpu_run.sh` run never claims the X display the user's desktop uses (`:1` on the test machine, the desktop compositor's Xwayland). Its Godot runs on Wayland inside cage and needs no X display at all; an Xvfb run uses a display number nobody's desktop holds.
Depends on: none
Constraints: AGENTS.md Verify (SCREEN ask: nothing on the user's screen; never bypass slots or another session's lock); FIX.958 (the display choice lives in headless_gpu_run.sh only). No per-machine display number in prose or code: if a number is needed it is a `machine.conf` key.

Fact and owner: the off-screen display choice, `tools/headless_gpu_run.sh` (check `tools/facts.py who tools/headless_gpu_run.sh`; "new: off-screen display" adds the row if none).

## Acceptance

- With the user's desktop running (its Xwayland on `:1`), a cage run of `tools/headless_gpu_run.sh` starts no X server on `:1` and leaves the X lock file and socket of `:1` untouched while it runs.
- A second off-screen run started during a cage run (cage or Xvfb, `--xvfb-number` absent) still finds a display and neither run touches `:1`.
- Real captures still draw the same pictures as before (one existing capture, compared).

## Validation

Reproduce: on the test machine, start a cage run (`tools/headless_gpu_run.sh --display=cage ...`) and list the X sockets and lock files during the run; then start a second off-screen run with Xvfb and no `--xvfb-number`. On 2026-12-17 the lab capture only went through with `--display=xvfb --xvfb-number=97`.
Checks: a shell or Python test that runs the display choice with a fake desktop lock on `:1` and asserts the run picks no `:1`; one real cage capture.

## Decisions and evidence

- Seen 2026-12-17 by mume-b3: while another session's cage loading run was going, the lab capture's display clashed on `:1`; `--display=xvfb --xvfb-number=97` avoided it. Which process took `:1` first (cage's Xwayland or the desktop's) was not traced; the fix starts by tracing it.
- Proposal (mume-b3, not decided): run cage without Xwayland (the Godot inside uses `--display-driver wayland`), or, if this cage cannot, give its Xwayland a display from a machine.conf key.

## Handoff / resume

Updated: 2026-12-17 Europe
Commit: none
Implemented: nothing yet
Validation: none
Next action: trace which process holds `:1` during a cage run, then fix the display choice in headless_gpu_run.sh
Blockers / unverified: the exact clash is not yet traced
