---
id: "FIX.1540"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "a high view left at 5000 comes back at 5000"}
topic_plan: "self"
fast_check: "tests/view_modes_smoke.gd"
deep_check: "tests/instance_surround_smoke.gd"
implementers: ["Shader", "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"]
landed: "7917ebb153c8 2026-12-23"
landed_work: "7917ebb153c8"
review: {"reviewer": "Shaders fresh reviewer", "model": "sonnet", "day": "2026-12-23", "sha": "7917ebb153c8", "verdict": "land", "check": ["view_modes_smoke"], "source": "storage topics/shaders-1221/1540-review.md round 2", "topic": {}, "recorded_by": "a0f3e61f-8aa3-52d3-afe6-f36ffda03312", "landed": "7917ebb153c8 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1540 — A profile's high view farther out than 400 comes back at 400
## Goal and scope

Request: the user, 2026-12-23: "i do not want another a zoom limit in outer world. Instance zoom limit was there an is ok."
On a saved far zoom: "Saved - no idea."
Outcome: the bare 400 cut in CameraController.restore_view() goes and nothing replaces it. Instances keep their limit (FIX.15).

## Acceptance

- A high view left at 5000 in the open world comes back at 5000 when the profile is loaded.
- A kept zoom that is not a finite number leaves the view as made.
- Inside an instance the camera is still held to the instance's limit.

## Validation

- tests/view_modes_smoke.gd (red with the old line)
- tests/instance_surround_smoke.gd

## Decisions and evidence

Shaders lead, not the user: a saved zoom comes back as left. An instance pulls the player's zoom in and that value is then
kept, as play does today; that stays. Review: storage topics/shaders-1221/1540-review.md. Not measured: what a far start costs in loading.

## Handoff / resume

Updated: 2026-12-23
Commit: 7917ebb153c83c51e6101556d4eb2588196665de on fix/1540-zoom-limit-1223
Validation: gate 5 of 5, storage topics/shaders-1221/gate-1540.log
Next action: land

## Note 2026-12-22

CameraController.saved_view() writes the high view's zoom as it stands (seen: 1661.53), restore_view() clamps it to 400.0, while the rig lets the map go out to 12000 (startup_watch.gd). So a profile changed or loaded again brings the camera nearer than it was left. Seen in tests/capture_console_smoke.gd: '#discovery keeps the view and every character setting' and '#discovery off leaves the view and the character settings as they were' (red on fix/crown-dots-1346 at 8029ebd071, 2026-12-22 11:11, and on merge/client-1222; both hold prep/afterbake-1222). The clamp is from before 2026-12-01. Not known: whether the test is red on main alone, and what sets 1661 in that run. Done when saving and restoring use one limit with one owner and capture_console_smoke is green.

## Note 2026-12-22

Correction, 2026-12-22 22:25: the red of capture_console_smoke is not older than package h, as the note above suggests. The coordinator's bisect: green on main 89cca6448a, first bad e95d44c037, the merge of FIX.1474, reverted since on prep/afterbake3-1222. FIX.1474 makes the test wait 120 frames after a far #cam pose; CameraController.keep_view() saves a pose left for 1.5 s, so the 1661 is saved, and restore_view() clamps it to 400. Both rules stand in main's camera_controller.gd. Open: a probe on main (zoom 300 and 1200 left for 3 s, saved, restored) says whether a player loses a zoom past 400; only then this ticket is a fault of its own. Related: FIX.1474.

## Note 2026-12-23

CONFIRMED 2026-12-23 by the probe, run at ca0eda53cd (camera_controller.gd is the same as on main 1f05d372e1): the rig's max_zoom is 12000; a high view set to 300 is saved and restored as 300; one set to 1200 is saved as 1200 and restored as 400. So a zoom past 400 is lost when a profile is loaded again. Cause: the fixed 400.0 in CameraController.restore_view(), while the rig's own limit is max_zoom: two limits for one fact. The repair: restore_view asks the rig for its limit. The probe set the camera's size directly, it did not turn the wheel. It touches the same path as FIX.1474 (reverted after it turned capture_console_smoke red): look at both together. The user is asked whether a profile shall keep a far zoom.

## Note 2026-12-23

Not begun here; the UX & UI track's landings are done (main 53801977dd), so nothing is in flight that touches the camera.

## Note 2026-12-23

The user, 2026-12-23: 'I don't know, i do not want another a zoom limit in outer world. Instance zoom limit was there an is ok.' So: the 400 in restore_view() goes, nothing replaces it; the open world keeps only the limit play already has (12000 or 2.5 times the map), instances keep theirs (FIX.15).

## Note 2026-12-23

2026-12-23, on whether a SAVED far zoom comes back: the user, 'Saved - no idea.' So that part is the Shaders lead's decision, not the user's: it comes back as left, since the user wants no further limit in the open world and an instance still pulls it in.

## Note 2026-12-23

Request: the 400 cut in CameraController.restore_view() goes; the open world gets no further limit; instances keep theirs (the user's words above). Acceptance: a high view left at 5000 comes back at 5000 (tests/view_modes_smoke.gd, red with the old line); a zoom that is not a finite number leaves the view as made; inside an instance the camera is still held to its limit. Review: storage topics/shaders-1221/1540-review.md; its faults 1 and 3 repaired. Its fault 2 (an instance pulls the player's zoom in, and that value is then kept) is how play works today, with or without this ticket, and stays as it is: Shaders lead's decision.

## Independent review 2026-12-23 · 7917ebb153c8 · Shaders fresh reviewer

- reviewer: Shaders fresh reviewer
- model: sonnet
- day: 2026-12-23
- sha: 7917ebb153c8
- verdict: land
- check: view_modes_smoke
- source: storage topics/shaders-1221/1540-review.md round 2
- recorded_by: a0f3e61f-8aa3-52d3-afe6-f36ffda03312

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
