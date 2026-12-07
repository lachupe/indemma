---
id: "FEAT.463"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "feat/report-button-463"
stage_note: "flag passes live; the map-requests page still to be seen"
landed: "2cacd5c18407 2026-12-03"
---

# FEAT.463 — Report button in the top bar runs #createticket; a wizard page explains map requests
## Goal and scope

The user, 2026-12-02 (exact words):
> Report ticket needs a ticket, leads to the same alias executes that i used at the moment.
> Just add a button in the menu up there on the right side. Now sure about the icon.
> Add wizard page explaining how it works

- A button on the right of the top bar that does exactly what typing `#createticket` does now (the same path:
  MapeditRequest.send / FindsShare.queue_request, the picture question included).
- A wizard page (the start-up wizard's pages) explaining map requests: what a request is, that it goes to the project
  only in the data collection program, the picture, where it waits (the outbox) and what happens to it.
- Icon: not chosen by the user; propose one (a flag or a speech bubble with a pin) with the look.

Fact and owner: the request path stays MapeditRequest's; the button only calls it.

## Acceptance

- The button and `#createticket` make identical requests.
- The wizard page is reachable again from the menu.

## Validation

Client smokes for the changed HUD/menu parts in quick_gate; the user's look on a live session (online play).

## Decisions and evidence

- Icon open: the user, "Now sure about the icon." Proposed (worker, 2026-12-02): a drawn flag (pole and pennant) in
  the corner row's own drawn glyph set (EdgeMenu.GlyphButton, beside the grid, magnifier and menu glyphs), tooltip
  "Report a map problem here (same as #createticket)". For the user's look.
- The button asks what is wrong in the prompt field (as the magnifier asks for a room) and runs the answer as the
  typed line `#createticket TEXT` (CommandRunner.ask_ticket() -> run_typed()): one path, identical requests.
- No start-up wizard exists yet (FEAT.442, the newcomer guide, is open). The page is built as the guide's first page,
  src/runtime/hud/guide/map_requests_page.gd, a plain window opened from Game › How map requests work… (beside Data
  collection program…); FEAT.442 takes its words in when it builds the wizard.
- The developer capture mark keeps "● capture" and gets a tooltip (the user, 2026-12-02: "capture (with a tooltip!)
  seems ok").

## Live evidence 2026-12-03

Live test 2026-12-03 10:14-10:19 CET, Idwar online on Indemma's main of that morning through the sandbox MMapper (release build session).
PASS for the flag: the report flag (top bar, tooltip "Report a map problem here (same as #createticket)") opens the prompt asking what is wrong (<storage>/play-test/runs/2026-12-03-shots/06-report-over-inventory.png); cancelled, no ticket sent.
NOT SEEN: the "How map requests work" page (Game menu). Stays at shots for that page.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: feat/report-button-463
Implemented: report flag (EdgeMenu.report_button -> HUD › Report a map problem… -> CommandRunner.ask_ticket());
  MapRequestsPage (Game › How map requests work…); capture mark tooltip
Validation: mapedit_request_smoke (flag request == typed request), menu_smoke, live_capture_smoke; quick_gate
Next action: land; show the user the flag icon and the page on a live session
Blockers / unverified: none

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all: neither the report button on the right of the top bar nor the wizard page on map requests is shown
Missing view: not a room picture: UI capture of the top bar's right side with the report (flag) button, the #createticket question it opens, and the wizard page 'How map requests work' open
