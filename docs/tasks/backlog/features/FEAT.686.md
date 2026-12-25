---
id: "FEAT.686"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "request_picture_smoke green: the grab reads the HUD's own viewport picture, taken before the question"}
topic_plan: "self"
fast_check: "tests/request_picture_smoke.gd"
deep_check: "finds_share_smoke, menu_smoke; live #createticket on a drawn screen"
implementers: ["aa8fe95b-af56-4d9b-9b64-e42ee5f1d3e9"]
landed: "8313b4a9e1a3 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.686 — Request pictures show the whole screen, HUD included
## Goal and scope

Request: the user, 2026-12-20 (below): HUD in report pictures; chose "whole screen".
Outcome: the picture with a #createticket / mrequest is the root viewport's last drawn frame, read when the command is
typed and before the picture question is drawn: HUD windows, chat and log text included. The question and the menu say
so. Ask / Always / Never, the 1920 px cap and the WebP encoding stay.
Depends on: none
Constraints: ADR 0438 (new, replaces FEAT.363's 3D-view-only picture); ADR 0250 (requests carry no engine errors).

Fact and owner: none (a client picture, no geometry fact).

## Acceptance

- In the game, #createticket with Attach picture: the uploaded picture shows the HUD windows, chat and log as on screen,
  and not the picture question.
- The question reads "Add a picture of your screen to the request?" and names windows, chat and log text.
- Ask / Always / Never behave as before (request_picture_smoke, finds_share_smoke).

## Validation

- tests/request_picture_smoke.gd (the grab reads the HUD's own viewport picture; taken before the question is put),
  tests/finds_share_smoke.gd, tests/menu_smoke.gd (the renamed Always entry): all green on the edit machine.
- Live follow-up: one #createticket on a drawn screen to see the HUD in the picture (headless draws nothing).

## Decisions and evidence

- ADR 0438 records the user's choice (whole screen). Standing summary: "Player requests and their pictures".
- GpuReadback.screen() reads anew each time: GpuReadback.image() caches on the texture, which would give a later request
  an earlier screen.

## Handoff / resume

Updated: 2026-12-20
Commit: feat/686-hud-pictures-1220
Implemented: root viewport grab, dialog and menu wording, docs/mapedit-requests.md, smoke turned to HUD-present.
Validation: three smokes green; quick gate and handover check at hand-over.
Next action: land.
Blockers / unverified: the picture on a real drawn screen is not seen yet (live follow-up).

## The user, 2026-12-20
- "Can we enable HUD for screenshots? Quite some bug reports will be about HUD." (FIX.1269's report picture had no log window in it.)
- Asked how (FEAT.363 left the HUD out for privacy: chat, tells, log in the upload), the user chose **whole screen**: the
  picture is exactly what the player sees, HUD and text included. The picture popup says it shows the player's windows and
  chat; Ask / Always / Never stay. This replaces FEAT.363's "3D view only (no HUD windows, no chat/log text: privacy)".

## Scope
- src/runtime/features/request_picture.gd (grabs a SubViewport of the 3D camera only) → grab the root viewport's texture
  as shown, taken when the request command was typed, before the popup is drawn; keep the size cap and WebP encoding.
- RequestPictureDialog words: say the picture shows the whole screen, windows and chat included.
- tests/request_picture_smoke.gd: its "no HUD in the grab" check turns into "HUD in the grab"; finds_share comment and
  FEAT.363's design line updated.

## Left open by the review 2026-12-22

The user's request pictures of 2026-12-20 18:22 to 18:24 UTC (MAPEDIT.1517, 1518, 1519), about 19 hours after the landing, show no HUD; which build he ran is not recorded. Missing: one #createticket on a drawn screen of today's main with the HUD in the picture. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
