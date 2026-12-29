---
id: "FIX.2162"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "inside pictures of 111188 and 111186 hold after the bake"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2162-kit-room-sides-1228"
worktree: "mume3d-bf-1784"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/2162-kit-room-sides-1228", "started": "2026-12-28T10:41:25Z"}
track: "House kit track"
---

# FIX.2162 — Outdoor stone walls and wooden palisades stand inside rooms built of a people's own pieces (111188 west, 111186 north)
## Goal and scope

Request: the user, 2026-12-28, on pictures of 111188 and 111186: "What is this city wall doing in the building?" and "And this wood in the walls? What is it? Seems broken too".
Outcome: a side of a room built of a people's own pieces (kit) never lays the general outdoor course (battlement wall, palisade, hedge).
Measured (side_pieces.bin of fix/1986 @ 4b403580e4, edges.json.gz of main):
- 111187:east|111188:west, an open way between two roofed ledge rooms of Rivendell: `enclosure` pieces of the general kind "wall" and two `frame` posts, though the edge record names the kit doorway (house_parts/rivendell/gate). 111188 south, the same kind of record, gets the kit doorway.
- 111186:north, the closed side of the marble bridge: `core` pieces of the general kind "fence" (broken palisade, logs) behind the bridge's own railing. Its words: "white marble railings", "a slight recess in the cliff wall".
- Ways with a general wall and gate posts: 26 on the map; in 6 both rooms have kit walls: 113223:south|113254:north, 113223:west|113227:east, 3856:north|3857:south, 111187:east|111188:west, 123229:north|123230:south, 1766:east|1767:west. Open-air courts among them may be right (3856, 1766). Closed sides are not counted yet.

## Acceptance

- 111188 west shows the Rivendell doorway or an open passage, no battlement; 111186 north shows no palisade behind the marble railing.
- Every way and every closed side of a kit room that lays a general course is counted over the map and named as wanted (an open yard whose words say so) or cured by the rule.
- Red test before the cure.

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

28 Dec, the user: "Concentrate on bugfixes, which require no bake. Until the next bake is planned that is". This one needs a bake: it waits for the next planned one.

## Decisions and evidence

28 Dec, cause found, no code yet (storage/topics/bugfixing-1224b/2162-findings.md). Ways: side_kits.decide() sends every way between two stone faces to the land's field wall and rejects only MMapper INDOORS faces, not roofed kit faces; 4 ways, all Rivendell or Valinor. The bridge: kit_face.gd gives a rock closure kit facts only in INDOORS rooms, so 111186 north is composed as land and 'railings' is read as a fence. Decided by Bugfixing: cure A as planned; for B cure the missing kit facts in kit_face.gd (the root) after counting what else it changes, no rule that names a people. 8039|8042 is still unexplained and belongs to it. 99 sides of roofed kit rooms lay a general course; the camps and huts of Men among them are to be read before they are called right.

## Decisions and evidence

29 Dec, the user: "All the house kits and town tickets assign to house kit track." Handed from Bugfixing to the House kit track. Earlier work: branch fix/2162-kit-room-sides-1228; read the notes above before starting anew.
