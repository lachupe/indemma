---
id: "FIX.2507"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "side_rock_faces_smoke: no inward face"}
topic_plan: "self"
fast_check: "side_rock_faces_smoke"
deep_check: "landing gate"
track: "Bugfixing"
landed: "c257659947be 2027-01-01"
landed_work: "c257659947be"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of review 416", "model": "Claude Opus 5.6", "day": "2027-01-01", "sha": "0821cb0411", "verdict": "land", "check": ["side_rock_faces_smoke"], "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "c257659947be 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2027-01-01"
---

# FIX.2507 — side_rock_faces_smoke red in one worktree: 8 faces of the angular rock have normals pointing inward
## Goal and scope

Request: reported by House kit on 2027-01-01 (see the note below).
Outcome: every face of the angular rock is lit from its outside.

## Acceptance

- side_rock_faces_smoke finds no inward normal on any angular rock.

## Validation

Test: side_rock_faces_smoke. Independent review 394 on 2027-01-01 (storage/topics/bugfixing-1230/review-392-397.md).

## Decisions and evidence

Mended: src/runtime/rooms/rock_detail.gd settles the normals (fix/facing-and-rock-0101 @ 50a45cc661, in fix/client-bundle-b-0101).

## Handoff / resume

Updated: 2027-01-01 (CET)
Next action: land, then close

## Note 2027-01-01

Reported by House kit, 1 Jan 2027, on the shared bake branch and without its changes: m1121_rock_angular has 8 faces whose normals point inward, limit 0 (rule of FIX.1205, closed 25 Dec); the model's file is unchanged since 19 December. The gate of main for 0.6.3 did not have this check red, so first compare the imported mesh of that worktree with main's: an older or different import is the likeliest cause, not proved. Cure the model or the import; do not raise the limit.

## Validation

Test only: side_rock_faces_smoke, no face of the sculpted angular rock points inward.

## Independent review 2027-01-01 · 50a45cc661 · independent reviewer of reviews 392-407

- reviewer: independent reviewer of reviews 392-407
- model: Fable 5.2
- day: 2027-01-01
- sha: 50a45cc661
- verdict: land
- check: side_rock_faces_smoke
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2027-01-01 · 0821cb0411 · independent reviewer of review 416

- reviewer: independent reviewer of review 416
- model: Claude Opus 5.6
- day: 2027-01-01
- sha: 0821cb0411
- verdict: land
- check: side_rock_faces_smoke
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
