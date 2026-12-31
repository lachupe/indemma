---
id: "FIX.2036"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in a test and in pictures of one face per cover kind"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Bugfixing", "Hardening", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f6ad1a0caca9 2026-12-31"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "1a7391689673", "verdict": "land", "check": ["test_side_pieces.py"], "remaining": "gate at this SHA; the gap's width scaling and the hinge height are unguarded by tests; pictures after the bake", "source": "storage/tmp/hardening/review-2036c.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "f6ad1a0caca9 2026-12-31"}
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2036 — A found secret door before a model belongs on the model's own wall
## Goal and scope

Request: the user, 27 Dec: "The door just appeared out of nowhere."
Outcome: where a model draws the far side, a found secret door sits on the model's own wall where the way meets it. 90 secret faces whose drawer is a model in another frame were left as they were by FIX.1957: 39 course cover (101718 south, 114594 north, 107235 west), 27 leaf cover on a wall (12855 east, 18798 north), 24 leaf cover without a wall (1048 east). Source and pictures: storage/topics/bugfixing-1224b/1957-findings.md, last part. Not measured: whether any of 104 ordinary faces of the same kind (101788 south, 103154 east, 110582 east) show no door at all.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Every found door of these 90 faces is seated in a wall or is the model's own door, seen in pictures of one face per cover kind.
- Unfound (ADR 0504): a building or a natural thing that can stand by itself stands there shut and nothing tells of the way; a mere mouth or opening shows nothing. No model appears only on finding, except such openings.
- A test holds the rule.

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

## Decisions and evidence

Pictures of the closed openings judged on 27 Dec (storage/topics/bugfixing-1224b/seen-2036-c1.png, c2, c3): shut doors at 13143, 14278, 3144 and the choked breach at 5284 accepted; the board cover on hollow trees (554, 17329, 11307) rejected, the hollow is to be closed as whole bark.

## Decisions and evidence

Bark covers of hollow trees and the leaf covers at 1191 and 11446 accepted from pictures on 27 Dec (storage/topics/bugfixing-1224b/seen-2036-bark/). Part 1 @ d149243020 in review 84 for tonight's bake. Remainder: slightly ragged patch edge at 554 seen at three times enlargement.

## Independent review 2026-12-27 · d14924302067 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: d14924302067
- verdict: land
- check: test_way_stands.py
- remaining: part 2 (door seats); after the bake test_no_unfound_way_is_unnamed_without_a_row must run; pictures
- source: storage/topics/bugfixing-1224b/review-independent-84.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 18f04219bcb3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 18f04219bcb3
- verdict: land
- check: test_way_stands.py
- remaining: After the bake: test_no_unfound_way_is_unnamed_without_a_row runs; look at the eight new fronts. Second half (door seats) follows.
- source: storage/topics/bugfixing-1224b/review-independent-87.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

27 Dec: in fix/bugfixing-joint-1227v @ dd3de27944 for tonight's bake, by way of the laptop's joint branch. Landing gate there: one red, small_town_smoke (117690), expected until the found refresh and the bake.

## Decisions and evidence

28 Dec: door seats are reworked to three values (front, line, open); see storage/topics/bugfixing-1224b/2036-findings.md.

## Decisions and evidence

28 Dec, pictures judged (d8a0f9447d): mill 117336, barn 118836 and 117032 good; 101771 e (arched house door alone in a low wall, the old gate still behind it, against the words 'rickety gate'), 118489 s (leaf over the tower's own arched door) and 12343 n (round frame in a square opening) rejected. Rulings: in a line a low gate as the words say; at a front the leaf takes the doorway's shape without its own frame; a painted door is the building's own. Side finds: FIX.2142, FIX.2143.

## Decisions and evidence

28 Dec: second half stands on fix/2036-seat-rework-1227w @ 05b5675f3f, tests green, no gate, no sheet yet; it needs a bake and waits for the next planned one. Left, in order: storage/topics/bugfixing-1224b/2036-findings.md, State at the stop (pictures of 121458 with solid walls, the sheet, gate, review).

## Independent review 2026-12-29 · b55415eec7be · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-29
- sha: b55415eec7be
- verdict: hold
- check: model_seat_smoke, test_way_sides_carried.py, test_model_seat.py
- remaining: 104711 e and 117032 w: the other way's 3.5 high gate stands before the building's own door (user's ruling); a picture of 121458 n with the whole leaf; the sheet
- source: storage/tmp/hardening/review-2036.md
- holders: indemma-reviewer (fresh agent)
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Note 2026-12-29

29 Dec: main merged, branch fix/2036-seat-rework-1229 @ b55415eec7. Review HOLD. Waits on the user: the tall plank gate of the second way into the same building (104714 w, 118228 e) stands free before the barn's and the stable's own door; low field gate, none, or as it is. Then pictures, gate, review, and a planned bake.

## Note 2026-12-29

The user, 2026-12-29, asked about the tall timber gate standing free before the barn door (104711 e; low field gate, no gate, or leave it): "1 FIX, we need gate as tall as the fence and standing together with the fence". So: the gate is as high as the fence it belongs to and joins it; no tall gate stands free.

## Note 2026-12-29

The user, 2026-12-29, asked whether "as tall as the fence" holds for all gates in a fence, wall or hedge (148 more stand at 1.4, lower than their course) or only the 11 tall ones: "1 All of them". So every gate in a course is as tall as the course beside it; the cap of 1.4 goes where the course is measured, and no timber gate keeps its tall leaves in stone.

## Independent review 2026-12-29 · 71a1f36601b6 · independent reviewer, second round

- reviewer: independent reviewer, second round
- day: 2026-12-29
- sha: 71a1f36601b6
- verdict: hold
- remaining: gates in rooms drawn at a smaller scale come out too low (units); no test holds course_top()
- source: <storage>/tmp/hardening/review-2036b.md
- holders: indemma-reviewer (fresh agent), independent reviewer, second round
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 60f36e08d878 · independent reviewer, third round

- reviewer: independent reviewer, third round
- day: 2026-12-29
- sha: 60f36e08d878
- verdict: land
- check: test_side_pieces.py, test_leaf_seat.py, door_leaf_fit_smoke, model_seat_smoke, test_model_seat.py
- remaining: pictures after the bake (104711 e, 104714 w, 117032 w and e, 118228 e, 104517 w, 103030 w, 110497 w, 117674 s, 121458 n, the sheet); 114027:north|114113:south, a hidden gate about 1.41 high on face a
- source: <storage>/tmp/hardening/review-2036c.md
- held_by: indemma-reviewer (fresh agent), independent reviewer, second round
- answers: units per face's room scale (course_tops), tests from laid pieces to the leaf and to the drawn leaf, the game's flanks cap replaced by course_top
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 3da211296541 · independent reviewer, third round

- reviewer: independent reviewer, third round
- day: 2026-12-29
- sha: 3da211296541
- verdict: land
- check: test_side_pieces.py, test_leaf_seat.py, door_leaf_fit_smoke, model_seat_smoke, test_model_seat.py
- remaining: pictures after the bake (104711 e, 104714 w, 117032 w and e, 118228 e, 104517 w, 103030 w, 110497 w, 117674 s, 121458 n, the sheet); 114027:north|114113:south, a hidden gate about 1.41 high on face a
- source: <storage>/tmp/hardening/review-2036c.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · c3e5e5bd9eb8 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: c3e5e5bd9eb8
- verdict: land
- check: test_side_pieces.py
- remaining: the gap's width scaling and the hinge height are unguarded by tests; no bake or picture yet; the smoke run was the author's
- source: storage/tmp/hardening/review-2036c.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 1a7391689673 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 1a7391689673
- verdict: land
- check: test_side_pieces.py
- remaining: gate at this SHA; the gap's width scaling and the hinge height are unguarded by tests; pictures after the bake
- source: storage/tmp/hardening/review-2036c.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
