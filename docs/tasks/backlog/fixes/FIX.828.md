---
id: "FIX.828"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e70f2506138d 2026-12-03"
stage: "user"
stage_note: "live shot passes (prompt over a window)"
---

# FIX.828 — #prompt fields (the Report flag's, gtell/reply prompts, the room search) open under windows opened earlier: the prompt is not on the popup layer
## Goal and scope

The user, 2026-12-03 (exact words): "fix the issue with the ticket and likely all #promp dialogs not showing on top even
if they are opened after?"

Cause (read in code, main 76aa29b5f): CommandRunner mounts its PromptField with `hud.mount(prompt, Hud.Mount.ROOT, ...)`
(command_runner.gd:267), a plain child of the HUD's own layer, while every window (inventory, sheet, Characters...) is
mounted POPUP/MODAL on the popup layer above it (hud.gd add_popup). So a prompt can never stand over a window, whenever
it is opened. Fix at the source: the prompt lives on the popup layer (Mount.OVERLAY, which places itself) and comes to
the front each time it opens (move_to_front), and DialogStack keeps it the newest dialog, so Escape closes it first. One
rule for every prompt-like field: anything asking the player for input stands over the windows; a contract check that
no prompt is mounted ROOT.

## Acceptance

- With the inventory (or any window) open, the Report flag's prompt, a #prompt binding's field and the room search open
  over it, take the keyboard, and Escape closes the prompt first.

## Validation

A smoke opening a window, then the prompt: the prompt is above the window (later in draw order on the same layer) and
focused.

## Decisions and evidence

- None.

## Live evidence 2026-12-03

Live test 2026-12-03 10:14-10:19 CET, Idwar online on Indemma's main of that morning through the sandbox MMapper (release build session).
PASS: the Report flag's prompt ("map request (what is wrong here?)") opened on top of the open inventory window (<storage>/play-test/runs/2026-12-03-shots/06-report-over-inventory.png). Cancelled; nothing sent.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: build (small)
Blockers / unverified: none
