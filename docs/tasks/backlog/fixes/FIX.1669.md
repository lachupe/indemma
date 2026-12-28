---
id: "FIX.1669"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "at 37392 north and 37927 north the opening is clear and at 9204 east no black slit"}
topic_plan: "self"
fast_check: "tests/test_side_closers.py"
deep_check: "a bake and the three captures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "57018b20d81e 2026-12-28"
landed_work: "d67747a9cbe6"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1669 — A door slab fills half the opening at 37392 north and 37927 north; a black slit in the wall at 9204 east
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 37392 north and 37927 north the opening is clear: no door slab fills half of it (a37392-side-north.png, a37927-side-north.png).
- At 9204 east no black slit stands in the wall beside the arch (a9204-side-east.png).

Capture rooms: 37392 37927 9204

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

## Origin, 2026-12-24

Rest of FIX.1608 after the bake nb1233. The map has no door at 37392 north and 37927 north, yet a slab stands in half the opening. Pictures a37392-side-north.png, a37927-side-north.png, a9204-side-east.png in storage/topics/feat-633/review-43/claude-1221/after-bake-1224/. Not made by FIX.1608.

## Note 2026-12-25

2026-12-25 (Bugfixing): the slit at 9204 east is FIX.1681's fault (wall panel with faces turned inward). The slab at 37392 north is no door: it goes with the layer 'rooms' and is the plain wall of a neighbouring room on the grid, laid directly behind the doorway; 37392 stands half a room aside, so that wall covers the west half of its opening (storage/topics/bugfixing-1224b/1669-sheet.png). 37927 north has the same 8 m offset. Next: name the room and the rule, count the ways.

## Bugfixing 12-25: scope

37392 north is cured on fix/1669b-doorway-slab-1225 @ c151437e78 (picture a.png, box probe 0 triangles). 37927 north is another fault and moved to FIX.1718; 9204 east belongs to FIX.1681; the baked middle of 249 ways to FIX.1719.

## Independent review 2026-12-25 · c151437e783c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: c151437e783c
- verdict: hold
- check: face_opening_smoke
- remaining: openings of a room higher than the face's own must not cut the wall below their threshold
- source: storage/topics/bugfixing-1224b/review-independent-1669.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · e4c2bb618ea0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: e4c2bb618ea0
- verdict: land
- check: face_opening_smoke
- source: storage/topics/bugfixing-1224b/review-independent-1669.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Bugfixing 12-25: follow-ups from the review

None blocks the landing. 60835 south: the face is 7.67 high and 60817's open north way stands at 6.13, so a sill of 1.53 can stay there as before; take a picture. Tests still missing: an off-middle row on a west or east side, a made-up concealed way, the cliff path. The fallback on window.at has the wrong unit in rooms not one cell wide (FIX.1719). Not proven: that a face job already running ends before the discovery state is written.

## Seen in the new world

2026-12-26, world of nb1226, pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-163609-247617/pics. 37392 north: the opening is clear. 37927 north: NOT cured, stone wall fills the upper half of the opening (f37927_0.png). 9204 east: NOT cured, the black upright slit right of the arch stands over both courses (f9204_90.png); the same gap shows at 102075 north, see FIX.1922. 60835 south: one flat face of streaked rock texture with a square black hole above floor level (f60835_180.png).

## Seen in the new world

Correction: 60835 is one of the chasm's void rooms that stay undrawn on purpose, so its picture shows the chasm wall and is no fault.

## Rest at 37927 north

26 Dec: not a slab but the corridor 37921 between the two rooms; moved to MAPEDIT.1538. 9204 east is FIX.1681/FIX.1922 (stones wound inside out).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
