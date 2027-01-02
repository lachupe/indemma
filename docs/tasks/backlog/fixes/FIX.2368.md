---
id: "FIX.2368"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"visual": "No black shape stands outside the rock from the capture rooms"}
topic_plan: "self"
fast_check: "named by the worker"
deep_check: "landing gate and pictures"
stage: "in-progress"
branch: "fix/2368-openings-bake-1230"
worktree: "mume3d-bf-2368"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2368", "branch": "fix/2368-openings-bake-1230", "started": "2026-12-30T08:22:59Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing worker (Sonnet)", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a9eeff284ee0a5d16 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "8b2d89ea30c0", "verdict": "land", "check": ["waterfalls_smoke"], "remaining": "part a: the opening at 1384 north stands before its face; the count of mouths of that kind", "source": "storage/topics/bugfixing-1230/review-302.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
requests: ["MAPEDIT.1580", "967c2731a6d4394c7f185790781b400f"]
---

# FIX.2368 — A black sheet hangs in the air over the waterfall out of 100528, and its foam line floats above the pool of 104381
## Goal and scope

Request: a session, 2026-12-30, seen on main 39ef2040aa (details in the notes below).
Outcome: the dark of a cave mouth ends at the edge of its rock, and the foam of a fall lies on its pool.

## Acceptance

- From 104381 looking east and from 1384 looking north no black shape stands past the rock of the mouth.
- The foam line of the fall out of 100528 lies on the pool of 104381.
- Mouths of the same kind over the map are counted, before and after.
Capture rooms: 104381, 1384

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

## Note 2026-12-30

Seen on main 39ef2040aa from 104381 looking east. The river now falls out of the passage (MAPEDIT.1580, right), but the dark of the cave mouth is drawn as a flat black shape wider than the rock, its left end against the sky, and a thin bright water line lies clear of the pool, across the rock and past the fall's sides. From 1384 looking north the mouth under the causeway is also one flat black shape reaching past its rock edge. Expected: the dark ends at the rock's edge, and the foam lies on the pool. Capture rooms: 104381, 1384.

## Decisions and evidence

30 Dec, Bugfixing: the same black shape on a picture of main from 1384 north (storage/topics/bugfixing-1224b/main-1230-sheet1.jpg, view 1989): it fills the whole mouth and stands past the rock at the right.

## Decisions and evidence

30 Dec, for the next BAKE (no client cure holds; pictures 2368-before-after.png, plan 2368-findings.md in storage/topics/bugfixing-1224b). (1) 1384 north, 7349 south: the opening under the bridge stands 3.5 m before its face (FIX.2312, model_footing.gd abutment_to_shore) because the land there rises over it; the bake has to lower the ground from the face to the shore to the opening's floor, width 8 stays. (2) 104381 east: the dark of the hole is wider than the cliff behind it; the bake sets the cliff behind its whole width or the hole's record gets narrower. (3) The fall at 104381 is buried by the sloping cliff, only strips of water show: stand it off the face; the foot at the water's level is on fix/2368-mouth-dark-1230 @ 688f0fa130 (waterfalls.gd), not landed alone.

## State 2026-12-30 13:55 (Bugfixing)

Judged from before and after pictures (storage/topics/bugfixing-1230/2368-round3-sheet.jpg): at 104381 the water falls in front of the rock and meets the pool, and the dark of the hole lies on the cliff and ends at its edge: cured, no bake, branch fix/2368-hole-fall-1230 being made clean. 7349 south: the door sits on its rock, nothing to cure. OPEN: 1384 north, the opening under the bridge stands 3.5 before its face, its right side past the rock. Tried and rejected: a stone frame carried out to it (a flat slab, worse). Left: lower the ground before the opening in the bake (2368-findings.md a, choice 2; the road's end would drop about 4), or another shape for it; a decision with a picture.

## Independent review 2026-12-30 · 8b2d89ea30c0 · Opus reviewer a9eeff284ee0a5d16 (independent, read only)

- reviewer: Opus reviewer a9eeff284ee0a5d16 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 8b2d89ea30c0
- verdict: land
- check: waterfalls_smoke
- remaining: part a: the opening at 1384 north stands before its face; the count of mouths of that kind
- source: storage/topics/bugfixing-1230/review-302.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Landed 2026-12-30 (parts b and c)

fix/2368-hole-fall-1230 @ 8b2d89ea30 is on main (6e3ff35f04): the water from a hole and the dark behind it. Open: part a, the opening at 1384 north, which stands before its face. Likely cure: lower the ground before the opening in the bake (the road's end drops about 4); goes to the user with a picture before any code. The next commit here also takes the 'torn' check, with near and far, out of waterfalls_smoke (review 302: it can never fail alone).

## Decision 2026-12-30 (Bugfixing, part a)

30 Dec, Bugfixing decides part a from the reading; the user is not asked about this single place. 1384 (Beneath a Large Bridge): 'The river flows through here at high speed and plummets towards the north into darkness.' 100528 behind it (Within a Rocky Passage): 'The entire passage consists of smooth rock, undoubtedly molded by water.' So the way north is a mouth in rock that the river runs into: rock stands round the opening on both sides and above, the water goes in, and the road's end over it keeps its height (lowering the ground by about 4 is ruled out). The flat stone frame tried before stays out; the neighbour 7349, whose door is right, must not change. Not started.

## Player request held here 2027-01-02

Request 967c2731a6d4394c7f185790781b400f, the user's own report from room 1384 (Beneath a Large Bridge): "The entrance does not look right".
Picture: `<keep>/finds/request-pictures/967c2731a6d4394c7f185790781b400f.webp`. Looking north: a tall black brick sheet stands free in the
air over the pool, before the rock, at the way down. It is part a of this ticket (the opening at 1384 north stands before its face).
