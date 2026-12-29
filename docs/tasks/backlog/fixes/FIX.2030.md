---
id: "FIX.2030"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in a test and at the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
landed: "c215ba13a7fe 2026-12-28"
stage: "in-progress"
branch: "fix/bugfixing-joint-1228a"
worktree: "mume3d-bf-1787"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1787", "branch": "fix/bugfixing-joint-1228a", "started": "2026-12-28T08:22:01Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "73d33f7b0fc6", "verdict": "land", "check": ["frame_land_made_up_smoke"], "remaining": "the wall cut to the gate's height waits for a bake (fix/2030-gate-cut-1228)", "source": "storage/topics/bugfixing-1224b/review-independent-117.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
track: "House kit track"
---

# FIX.2030 — Two rooms draw their shared wall with different openings, the upper one more open (37854/37852, 117675/119463, 117712/119366, 117713/119462)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Both rooms of a shared wall draw the same openings at the four named places and over the map.
- An unfound way opens the wall from neither side.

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

## Finding

From FIX.2009 (storage/topics/bugfixing-1224b/2009-findings.md): of 217 faces built by both rooms 4 differ in their openings. Openings compared, not meshes; no picture seen. Three of the four stand beside a lifted house: look again after FIX.1978 is baked.

## Possible leak

Review 61: openings_of() (map_room_view.gd:665) does not skip secret and shut ways as own_openings() does, and asks side_concealed instead of HouseDoor.kept_from() for a third room. By reading only, no real place shown. First prove whether an unfound way opens the neighbour's wall; if so cure that first.

## Independent review 2026-12-27 · 588c51decdb1 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 588c51decdb1
- verdict: land
- check: face_opening_smoke
- remaining: the bake half (wall over a way under a raised room, 37854 north) is on hold; pictures of 101438 and 37854 n after its bake
- source: storage/topics/bugfixing-1224b/review-independent-75.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

Client half merged into fix/bugfixing-joint-1227t @ faf565d717f0b0b324fc90108e8ad96549fee279; the bake half is reworked on fix/2030-under-ways-bake-b.

## Independent review 2026-12-27 · 7efbc6354002 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 7efbc6354002
- verdict: land
- check: face_opening_smoke
- remaining: after the bake: under_ways in the header equals the 6 sides of 2030-findings.md, no foot course in those mouths, pictures of 101438 and 37854 n
- source: storage/topics/bugfixing-1224b/review-independent-76.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: does NOT hold at 37854 north: two orange rectangles in a smeared piece of wall (storage/rented/results/probe-look-nb4-1228-1228-075758-3343818/pics/2030_37854n.png). 101438 and 120176 are fine. Back in work.

## Decisions and evidence

28 Dec, client half fix/2030-soil-beside-door-1228 @ 904db4a199 judged on pictures (before: probe-look-nb4-1228 2030_37854n.png, after: probe-client2-1228 37854_n.png): the orange patches are gone, black vertical lines are left at their edges; back to the worker, not gated. Baked half: fix/2030-gate-cut-1228 @ 4cf52d1eb8 (the way is still walled over).

## Decisions and evidence

28 Dec, client half 73d33f7b0f accepted by Bugfixing on 2030-sheet-after.png (two black lines at 37854 n gone); in review 117. The gate cut (fix/2030-gate-cut-1228) waits for a bake. Seen before and after: a small dark notch at 37852 s, a lighter panel at 37854 n.

## Independent review 2026-12-28 · 73d33f7b0fc6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 73d33f7b0fc6
- verdict: land
- check: frame_land_made_up_smoke
- remaining: the wall cut to the gate's height waits for a bake (fix/2030-gate-cut-1228)
- source: storage/topics/bugfixing-1224b/review-independent-117.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

29 Dec, the user: "All the house kits and town tickets assign to house kit track." Handed from Bugfixing to the House kit track. Earlier work: branch fix/bugfixing-joint-1228a; read the notes above before starting anew.
