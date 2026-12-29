---
id: "FIX.2346"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "Both openings show a lit passage edge fading into shadow"}
topic_plan: "self"
fast_check: "a smoke or picture red before"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2346-passage-both-1229"
worktree: "mume3d-bf-2346"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2346", "branch": "fix/2346-passage-both-1229", "started": "2026-12-29T21:35:51Z"}
---

# FIX.2346 — Two open ways into the rock under bridges are flat black (11595 north, 1384 north)
## Goal and scope

Request: found 2026-12-29 by Bugfixing on pictures (round three of FIX.2312, pictures f and g); not reported by a player.
Outcome: an open way there shows a short passage that fades into shadow, as 7349 south does since FIX.2312 (OpeningDark.passage).
Depends on: none
Constraints: client only; the user's ruling in FIX.1985: a short passage that fades into shadow

## Acceptance

- 11595 north and 1384 north, open, at eye height: a lit passage edge fading into shadow, no pure black shape.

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

29 Dec, pictures of the merged state (storage/topics/bugfixing-1224b/2312-merged.png): 7349 south shows the passage, 11595 north and 1384 north are pure black though the same drawer (CaveMouth.build_abutment_opening) makes them. Since f02b6da794 (an opening as wide as its way) the black at 1384 fills nearly the whole pier; check whether that width is meant there. Also check FIX.2347 against the new wooden leaf: 7349 no longer turns a stone rim.

## Decisions and evidence

29 Dec: cause: the passage behind a bridge opening (OpeningDark.arch_fan, called by build_abutment_opening in cave_mouth.gd) had no normals under a lit material and faded to black. Cure on fix/2346-black-openings-1229 @ bc0f564178; its first version left 7349 too dark, the last one is not pictured yet. 1384's width is old baked data: data/cave_shell_pilot.json asks for 8.0 (MAPEDIT.1565, the user's ruling), so the next side bake makes it wider, not narrower.

## Decisions and evidence

29 Dec 21:05: three tries rejected by picture (2346-before-after.png, 2346-tip.png, 2346-third.png in storage/topics/bugfixing-1224b): fan normals out of the face, normals up, and the bridge's rubble with a fade in the vertex colour. The cause is in opening_dark.gdshader shape 5, which cuts the ambient light (AO 0.3) and the colour, so in a bridge's shadow nothing is left. Last try: the original drawing, only the ambient share at the front corrected, on fix/2346-passage-shade-1229. Never land fix/2346-black-openings-1229.

## Decisions and evidence

29 Dec 21:30: fourth try rejected by picture (2346-passage-shade.png): with the ambient share and the rock's colour at the front, 7349 is good by day, 11595 and 1384 stay pure black. So two causes stand together: the shader's cut (cured on fix/2346-passage-shade-1229 @ 8ea6e18050) and the fan's missing normals (round 1: with real normals joints showed in shade, but with the cut still in, 7349 was dark). Not tried: both cures together. Waits for the user's word; never land fix/2346-passage-shade-1229 or fix/2346-black-openings-1229 as they are.

## Decisions and evidence

29 Dec, the user on 2346-passage-shade.png (7349 with its lit passage, 11595 and 1384 black in the bridge's shade): "Looks good to me". Read as: the look is accepted, no further try. The game keeps the drawing it has, which differs from the picture only in the slightly paler front ring at 7349; neither fix/2346 branch is landed.

## Closed by the user, 2026-12-29

> Looks good to me

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

## Decisions and evidence

29 Dec 21:25, correction: the user answered "Try" to the question of one more try with both changes together. The closing a few minutes earlier was a wrong reading of "Looks good to me" by the Bugfixing session. The fifth try runs on fix/2346-passage-both-1229.

## Decisions and evidence

30 Dec: the fifth try, both cures together (fix/2346-passage-both-1229 @ 899d6f4ab3), failed on the pictures: still black at 11595 and 1384, and darker than before at 7349 by day. Agreed beforehand with the user: stop here, the openings stay as they are. Never land any fix/2346-* branch: an older commit in them carries an untrue Fixes and Changelog line. Findings: storage/topics/bugfixing-1224b/2346-findings.md, round 5.
