---
id: "FIX.1540"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["Shader"]
review: {"reviewer": "Shaders fresh reviewer", "model": "sonnet", "day": "2026-12-23", "sha": "7917ebb153c8", "verdict": "land", "check": ["view_modes_smoke"], "source": "storage topics/shaders-1221/1540-review.md round 2", "topic": {}, "recorded_by": "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"}
---

# FIX.1540 — A profile's high view farther out than 400 comes back at 400
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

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
