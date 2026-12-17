---
id: "FIX.919"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "378591106db8 2026-12-16"
asked_user: "2026-12-16 378591106db8 b89ac98cf788daa1 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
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

## Branch review 2026-12-16

Branch origin/fix/ui-fit-918 (reviewed 2026-12-16): port only the finds_share.gd change (commit 5c9a865ac on that branch, +25/-116, and check_held in request_picture_smoke) onto main: src/runtime/features/finds_share.gd:170-171 still files held requests with "no picture of a view long gone". The branch's layout half (FIX.918 windows fit, FIX.920 DialogStack) is obsolete: landed on main another way (19e26ff0c8, ADR 0319 `ui.window_fits`). Also ask whether the settings-tabs-on-top idea (ADR 0263, FEAT.432) was dropped on purpose; if wanted it is a new ticket on the new window rule.

Slice 1 (2026-12-16, branch fix/919-held-picture-1216): FindsShare.queue_request() takes the view for a held request
(new_entry), and set_joined() routes each held entry through route(), the path every request takes; request_picture_smoke
check_held covers ask, Attach and never. Ported from the obsolete fix/ui-fit-918 (5c9a865ac); its window-layout half is not.
Slice 1 validation: request_picture_smoke (check_held) and finds_share_smoke pass; the quick_gate's only red, menu_smoke, is red on main too.
