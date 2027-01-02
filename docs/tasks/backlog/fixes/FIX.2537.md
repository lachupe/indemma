---
id: "FIX.2537"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-lorien"
verification: {"scenario": "no upright brown face on the banks"}
topic_plan: "self"
fast_check: "test_hillside"
deep_check: "pictures at 21959 and 21966 after the bake"
stage: "in-progress"
branch: "mapedit/lorien-bake-0102"
worktree: "mume3d-bugs-lorien-0102"
assignment: {"session": "5c235dbf-c890-43d7-a356-d05fe72d88a6", "name": "bugs-lorien", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-bugs-lorien-0102", "branch": "mapedit/lorien-bake-0102", "started": "2027-01-02T12:24:09Z"}
implementers: ["5c235dbf-c890-43d7-a356-d05fe72d88a6", "bugs-lorien"]
review: {"reviewer": "lorien-reviewer-6", "model": "opus", "day": "2027-01-02", "sha": "70083b157cb5", "verdict": "land", "check": ["test_frame_course.py"], "source": "fresh read-only agent started by bugs-lorien, wrote none of the code; range 5eef7dc514..70083b157c, after lorien-reviewer-5 held 77a8e02812", "topic": {}, "recorded_by": "5c235dbf-c890-43d7-a356-d05fe72d88a6"}
---

# FIX.2537 — The garden stream of Caras Galadhon has square stepped banks with brown cut faces beside the bridge 21966
## Goal and scope

Request: stepped square banks with brown cut faces at 21959 and 21966; brown planks on the banks (FIX.2531)
Outcome: the banks meet the bridge and the garden as grass that falls to the water, with no square corner and no upright brown face
Depends on: none
Constraints: a room's words decide the look
Cause, as far as read: the land of a town is laid on a lattice and the bridge room keeps its square rectangle; the corners of bank and rectangle stay unrounded and the step between them is closed by an upright face in the soil colour. The code is `bake/side_pieces` (frame_land, frame_course), another session's files.

Fact and owner: the town's land, `bake/side_pieces/frame_land.py`

## Acceptance

- At 21959, 21965 and 21966 no upright brown face stands between the grass and the water.
- The shore runs on under the bridge without a square corner.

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

## Done, 2027-01-02

Cause found: a bank rises to the ground over 3 m, and where the stream swings near its room's edge the next room cut it off, so an upright face of up to 0.57 stood there. The bank now ends at the nearest floor (commit 5ce0c1e0e4). The square corners are the game's side and go with FIX.2542. Whole map: 15 of 617 spaces change, 7 to 54 dry bank points each, no water moved; asked the lead whether the 14 other towns may change. Test: test_frame_course, a bank reaches the floor beside it before its edge. Pictures at 21959 and 21966 are owed after the bake.

## One rule for all towns, 2027-01-02

Decision by the lead session (bugfixing subsessions, 2027-01-02), not the user's word: the bank rule holds in every town; the user is told that other towns change, and commit 5ce0c1e0e4 stays separate so that it can be dropped. The 15 spaces, dry bank points changed and largest rise in metres (no point went down, no water moved): lorien 50, 0.57; angmar 53, 0.49; the-path-over-the-bruinen 24, 0.38; the-grey-havens 54, 0.37; black-forest 20, 0.35; bree 45, 0.35; the-stoor-village 7, 0.34; emyn-foul-swamp 28, 0.33; rising-ridge 38, 0.32; rivendell-2 7, 0.31; watery-path-among-the-trees 7, 0.31; emyn-black-canyon 8, 0.29; dunland 14, 0.23; a-solitary-mountain 9, 0.22; valinor 7, 0.06. What stands there: nothing can float, since no point went down. No changed point rises past the floor of any room over it (rooms, bridges 21966 and 111186, pier 117627), so no floor, bridge deck or way end is buried. None of these rooms has a hand-placed piece. The dressing of Caras Galadhon (trees, grove, lawn) lies as before. Checked on the baked land's numbers and the hand layer, not on automatic props or in the game: those are placed by the bake itself and are to be seen in the pictures. Banks and water: every changed bank point beside water lies at least 0.12 over it. Steps: the upright at the next floor (0.06 to 0.57) is gone. Where the stream runs close to that floor the rest of the fall now lies between the last dry point and the water, 2 m apart: mostly 0.5, at most 1.10 in Lorien; a slope in place of an upright, but steeper than the open bank was there. In rivendell-2 one point over an existing cliff of 5.49 makes it 5.53. The game's side needs no change: frame_land.gd and frame_shore.gd have no bank rule, they draw the heights of the file and only decide which corners are joined smoothly. Shore corners join up to 2.0 over the water since FIX.2542 (1.0 before); five Lorien points are between 1.0 and 1.1, so this lands with or after FIX.2542. Pictures owed after the bake, standing on the bank: 21959 and 21966; 102784 A Black Lake (angmar); 113467 A Small Pier (the-path-over-the-bruinen); 1717 Sparkling Pond (the-grey-havens).

## Independent review 2027-01-02 · 70083b157cb5 · lorien-reviewer-6

- reviewer: lorien-reviewer-6
- model: opus
- day: 2027-01-02
- sha: 70083b157cb5
- verdict: land
- check: test_frame_course.py
- source: fresh read-only agent started by bugs-lorien, wrote none of the code; range 5eef7dc514..70083b157c, after lorien-reviewer-5 held 77a8e02812
- recorded_by: 5c235dbf-c890-43d7-a356-d05fe72d88a6
