---
id: "FIX.2535"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-lorien"
verification: {"scenario": "the stream of a made-up hillside falls with its slope"}
topic_plan: "self"
fast_check: "test_hillside"
deep_check: "Caras Galadhon after the bake of MAPEDIT.1854"
stage: "in-progress"
branch: "mapedit/lorien-bake-0102"
worktree: "mume3d-bugs-lorien-0102"
assignment: {"session": "5c235dbf-c890-43d7-a356-d05fe72d88a6", "name": "bugs-lorien", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-bugs-lorien-0102", "branch": "mapedit/lorien-bake-0102", "started": "2027-01-02T12:24:02Z"}
implementers: ["5c235dbf-c890-43d7-a356-d05fe72d88a6", "bugs-lorien"]
review: {"reviewer": "lorien-reviewer-6", "model": "opus", "day": "2027-01-02", "sha": "70083b157cb5", "verdict": "land", "check": ["test_hillside.py"], "source": "fresh read-only agent started by bugs-lorien, wrote none of the code; range 5eef7dc514..70083b157c, after lorien-reviewer-5 held 77a8e02812", "topic": {}, "recorded_by": "5c235dbf-c890-43d7-a356-d05fe72d88a6"}
---

# FIX.2535 — A stream cannot run down a stated hillside: a town's water has one level and the slope leaves every water point out
## Goal and scope

Request: found by the Lorien bug session while working on MAPEDIT.1854; the words: "As the stream leaves the crown of the hill, it starts its long journey ... Hurrying down the slope" (21972), "Flowing gently down the slope, heading southeast" (22008)
Outcome: where a space states a hillside, a stream room named on it has its bed and its water surface at the slope, from the crown to the foot; lakes and the sea stay level
Depends on: none. MAPEDIT.1854 waits for it
Constraints: a room's words decide the look; one owner of the water's height
Cause: `frame_land.make()` gives every body one level, and `frame_hill.lay()` takes `water == 0` only

Fact and owner: the town's land and its water, `bake/side_pieces/frame_land.py`

## Acceptance

- On a made-up hillside the bed and the surface of a stream room fall with the slope, and the water is never higher than its banks.
- A town without a hillside has the same land as before.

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

## What MAPEDIT.1854 needs from it, 2027-01-02

1. In frame_land.make() a stream room on a stated hillside takes its surface and bed from the slope at each point; no single level per body. 2. frame_hill.lay() stops skipping the water points of such a stream; the pool of 22010 (the fountain) stays level on the crown. 3. It must hold for a crown of about 1.6 m (22013 climbs to 1.05 m): rooms 22009, 22010, 21996 on the crown, the stream 22008, 21972, 21973 from there to the foot. 4. At 22008 the surface meets the crown's height, so 22009 beside it need not fall 1.6 m in half a room (0.2, over the limit 0.175). No hand row is needed from that work: the crown's statement in layout_hand.json and the tree ladders stay with MAPEDIT.1854.

## Done, 2027-01-02

Commits 7ae4db6e2f and c4630074ed on mapedit/lorien-bake-0102. Stream rooms the hillside names are one water where their floors meet (frame_hill.meet), the surface and bed follow the lowest ground across the stream in reaches 0.15 apart (frame_course.follow), downhill whatever the words say, level where a room stands and on a pool. Whole map before and after: 617 of 617 spaces byte-identical without the crown. Tests: test_hillside.Streams. No file format change, so the game needs no change; not seen in the game yet, that needs the next bake.

## After the first review, 2027-01-02

First review at 77a8e02812: hold. Four faults, all fixed in 1e26d0e9a8 with a test each in test_hillside.Streams: a stream ending in a waterfall stopped the bake; water stood up to 0.19 over its bank at two points of Lorien (a bank started from its own reach's level, not from the highest water beside it); the top of a raised deck was taken for ground, so the water rose under it; a bridge in the middle of the slope parted the stream. Whole map again: only Lorien's land changes, no water over a bank there. Second review at 70083b157c is running.

## Second review, 2027-01-02

Land at 70083b157c. Known limits, on made-up towns only, none on the map: two bridges in a row, and a bridge the hillside does not name whose deck is level with or below the uphill room, part the stream (the level case as before); a stream falling into a full lower river leaves one point 0.14 to 0.24 under water (less than before); over 255 reaches stop the bake with a message that names no town (bake rule 1.8 wants the name).

## Independent review 2027-01-02 · 70083b157cb5 · lorien-reviewer-6

- reviewer: lorien-reviewer-6
- model: opus
- day: 2027-01-02
- sha: 70083b157cb5
- verdict: land
- check: test_hillside.py
- source: fresh read-only agent started by bugs-lorien, wrote none of the code; range 5eef7dc514..70083b157c, after lorien-reviewer-5 held 77a8e02812
- recorded_by: 5c235dbf-c890-43d7-a356-d05fe72d88a6
