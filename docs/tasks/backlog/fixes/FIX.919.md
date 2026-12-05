---
id: "FIX.919"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/ui-fit-918"
---

# FIX.919 — A map request held for the data collection question is sent without the picture question after the player joins
## Goal and scope

The user, 2026-12-05, on v0.0.1: "One issue. The data participation program wasn't asked in the wizard, so first
ticket asked me about it. But after asking about program it did not ask about the screenshot".

Seen on the Worker: request af916cc3 (Cloak Room 5089, 01:08:29) arrived with no picture; the user sent it again
(ab2df29b, 37 s later) and that one asked and carried the picture (MAPEDIT.1358).

Cause: `FindsShare.queue_request()` holds a request while the player is outside the program (`held`) and opens the
program question; on joining, the held requests go through `file_request()` directly ("held while out of the program:
no picture of a view long gone", finds_share.gd near line 175), so the picture question never comes. The view is gone
by then because nothing took it.

Fix at the source: a held request takes the view at the moment it is typed (as `queue_request()` does for a member,
`RequestPicture.grab`), keeps it in memory with the request, and on joining goes through the same picture path as any
other request (the picture mode: ask, always, never). One path for every request; delete the held-only send.
A request declined at the program question is dropped with its picture, as now.

Fact and owner: whether a request carries a picture: `FindsShare` (the one sender); `RequestPictureDialog` asks.

## Acceptance

- Out of the program, #createticket, then join: the picture question comes for that request (in "ask" mode), and
  Attach sends the view as it was when the command was typed.
- In "never" mode no question and no picture; in "always" mode the picture without a question.
- A test (the finds smoke or a new one) covers the held request going through the picture path.

## Validation

quick_gate; the finds/share smoke.

## Decisions and evidence

- ADR 0209 / FEAT.442: the data collection question will be the wizard's last page; until the wizard exists the
  first request asks it, and even after it a player who said no and later joins hits this path.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none
Implemented: nothing
Validation: none
Next action: take the view in queue_request() for held requests and route them through the picture path on joining
Blockers / unverified: none

Slice 1 (2026-12-05, branch fix/ui-fit-918): FindsShare.new_entry() takes the view when the request is typed, held or
not; route() is the one path (never / always / ask); set_joined() routes the held entries; the held-only file_request
deleted. Check: request_picture_smoke check_held (ask: the question on Join, the picture as typed; never: no grab).
