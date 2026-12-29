---
id: "FIX.2161"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "inside pictures of 111188 and 111186 hold after the bake"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2161-kit-room-sides-1228"
worktree: "mume3d-bf-1784"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/2161-kit-room-sides-1228", "started": "2026-12-28T10:41:32Z"}
track: "House kit track"
---

# FIX.2161 — What a room of the storey above lays shows inside the room below it (111188 east and north, 111186 north)
## Goal and scope

Request: the user, 2026-12-28, on pictures of 111188 and 111186: "This is still broken though?". Found while judging FIX.1986.
Outcome: nothing a room of the storey above lays shows inside the room below it.
Measured (side_pieces.bin of fix/1986 @ 4b403580e4), Rivendell, where the storey above starts inside the height of the room below:
- 111188 east: the hedge of 7989:west (storey -2, `filler` thicket) hangs as green bundles before the door of the room below.
- 111186 north: the lattice railing of 104156:south (storey -2) hangs before the wall.
- 111188 north, 111186 north: the foot of the posts of 7991:south shows as a block under the ceiling.
FIX.1986 cures posts that reach below their own floor; courses, railings and the last bit of a post are left.

## Acceptance

- The three places show nothing of the room above from inside, and the room above keeps its own hedge and railing from its own side.
- The same case is counted over the map; the cure is a rule, with a test red before it.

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

29 Dec, the user: "All the house kits and town tickets assign to house kit track." Handed from Bugfixing to the House kit track. Earlier work: branch fix/2161-kit-room-sides-1228; read the notes above before starting anew.
