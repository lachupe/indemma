---
id: "FIX.2426"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["6e352f4533d7dbb3017ff37a7a25872a"]
verification: {"live": "In first person #createticket opens the consent dialog with a free mouse, it can be answered and the ticket is sent"}
topic_plan: "self"
fast_check: "smoke: a real dialog window frees the pointer and closing gives it back"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "mume-bc"]
landed: "16e0a2090f9b 2026-12-30"
landed_work: "93aab2595dac"
review: {"reviewer": "Opus reviewer ab246582998389ed1 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "93aab2595dac", "verdict": "land", "check": ["dialog_size_smoke", "dialog_pointer_smoke", "run_report_smoke"], "source": "storage/topics/bugfixing-1230/review-313.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "landed": "16e0a2090f9b 2026-12-30"}
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2426 — #createticket in first person: the consent dialog opens without the mouse, so it cannot be answered
## Goal and scope

Request: the user, 2026-12-30, by #createticket in Path to the Inn (map id 5770), client 0.6.0, request
6e352f4533d7dbb3017ff37a7a25872a, picture `<keep>/finds/request-pictures/6e352f4533d7dbb3017ff37a7a25872a.webp`:

> cannot create a ticket in FPS, first time it opens up a dialog, which also looked different. first was bigger, second time smaller. and the mouse is gone

The user, 2026-12-30, in chat: "The bug with consent and FPS is a blocker, must be fixed asap"

Outcome: any dialog window that opens while the view holds the mouse (first person, or third person turned by the mouse) frees it,
and looking resumes when the last one closes. The consent dialog can be answered and the ticket is sent.
Constraints: FIX.677 (an open dialog frees the pointer), FIX.919 (a held request asks for its picture on joining).

Fact and owner: whether the pointer is free: `CameraController.pointer_wanted()` and `DialogStack`; look the row up in docs/contracts/facts.json.

## Acceptance

- In first person, sharing not yet chosen: `#createticket TEXT` opens the consent dialog with a visible, free mouse; its buttons
  can be clicked; closing it gives the mouse back to the view.
- The same for the picture question (RequestPictureDialog) and every other dialog shown through `WindowPlace.popup` or `popup_centered`.
- The same in third person with "Mouse turns the camera in third person" ticked.
- The dialog has the same size and look at its first and second opening.
- A request typed before the consent is answered is not lost without the player knowing (see the second finding below).

## Validation

A smoke that opens a real DataProgramDialog while `look.looking` and asserts `pointer_wanted()` is true, then false after it closes;
the same for RequestPictureDialog. It must fail on today's main. Then a look in the running game: headless runs never capture the mouse.

## Decisions and evidence

Read in the code of main on 2026-12-30, not reproduced in a running game. The code named here is the same in v0.6.0.

1. Cause of the lost mouse: `CameraController.pointer_wanted()` (src/runtime/app/camera_controller.gd) asks `DialogStack.needs_pointer()`,
   which holds only `Control` dialogs, and then looks at embedded subwindows but counts only `PopupMenu`. `DataProgramDialog`,
   `RequestPictureDialog` and the other `AcceptDialog`/`ConfirmationDialog`/`FileDialog` windows are `Window`s, so none is ever counted.
   Fix the rule for all windows in one place, not for this dialog alone.
2. Lost requests: `FindsShare.queue_request()` keeps the request in `held`, in memory only. Closing the dialog unanswered calls
   `settle_offer()` and `drop_held()`. The picture's log shows two earlier requests waiting (0a6690a71031cb91d17f1bc0fe4bf9c5,
   8f22306b1f8a5a06a2df686a44145899); neither reached the Worker with the others. Whether they were dropped this way is not proven.
3. The changed size: not traced. Every #createticket before an answer opens the dialog again (`open_program()`), and `WindowPlace.popup`
   works its size out anew each time. Start there.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing takes it first, before its other tickets

## Independent review 2026-12-30 · 762d9bb7d7b2 · bugfixing-review-310

- reviewer: bugfixing-review-310
- model: opus
- day: 2026-12-30
- sha: 762d9bb7d7b2
- verdict: land
- check: dialog_pointer_smoke
- source: storage/topics/bugfixing-1230/review-310.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2026-12-30 · 93aab2595dac · Opus reviewer ab246582998389ed1 (independent, read only)

- reviewer: Opus reviewer ab246582998389ed1 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 93aab2595dac
- verdict: land
- check: dialog_size_smoke, dialog_pointer_smoke, run_report_smoke
- source: storage/topics/bugfixing-1230/review-313.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
