---
id: "FEAT.463"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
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

- Icon open: the user, "Now sure about the icon."

## Handoff / resume

Updated: 2026-12-02 CET
Commit: none
Implemented: none
Validation: none
Next action: build in a client worktree after FEAT.462; show the user the icon choice
Blockers / unverified: none
