---
id: "FIX.1983"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "The named sides read right in a picture and the same case is counted over the map"}
topic_plan: "self"
fast_check: "a unit test on the rule"
deep_check: "views after the bake"
landed: "1d677f42229a 2026-12-28"
stage: "in-progress"
branch: "fix/bugfixing-joint-1228a"
worktree: "mume3d-bf-1787"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1787", "branch": "fix/bugfixing-joint-1228a", "started": "2026-12-28T08:21:49Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "cd93c627b6bf", "verdict": "land", "check": ["test_face_cover.py"], "source": "<storage>/topics/bugfixing-1230/review-364.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.1983 — Hidden ways into rooms of no building are covered by planks or gates that may give them away
## Goal and scope

Request: found by the bug fixing session on 2026-12-27; no words of the user. Details in the notes below.
Outcome: no unfound hidden way shows planks, a gate or another sign of a passage (ADR 0504).

## Acceptance

- Each of the 41 faces is judged against the room's words: right, or giving a way away.
- 1048 east and 2227 north read as the plain side of their room before the way is found, in a picture.
- The rule is cured where the cover is chosen, not by a list of rooms.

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

## Found while checking FIX.1915

Of 186 concealed leaf-cover faces 93 lead into rooms of no building, and 41 of those carry no disguise, among them planks (1048 east, 2227 north) and gates. By data only; no picture yet. ADR 0504: a hidden way is never given away before it is found. Source: storage/topics/bugfixing-1224b/1915-findings.md.

## Independent review 2026-12-27 · 660e989d9da2 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 660e989d9da2
- verdict: hold
- check: test_face_cover.py
- remaining: full gate on the final commit; the 0.05 stop in gap_covers() counted over the map; the closed gap's foot on a slope; pictures after a bake; course-wall gates still open behind
- source: storage/topics/bugfixing-1224b/review-independent-62.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Landing

The branch lands together with its bake, never the code alone.

## Decisions and evidence

Decided (Bugfixing, 27 Dec): 12862 north keeps its gate, its own words name the dark entrance to the hut just north and FIX.512 lets a described gate stand. The notch before hidden mouths (111814 east, 2718 west) is FIX.2069. The branch lands only together with its bake.

## Independent review 2026-12-27 · df5aab2d3dcd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: df5aab2d3dcd
- verdict: hold
- check: test_city_ring.py
- remaining: merged onto the third batch with a green gate; count of covered ways in low or ruined rings; bake and pictures of 105467 n, 18799 e, 13964 w, 9191 s, 13228 n
- source: storage/topics/bugfixing-1224b/review-independent-75.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 8c66f2b6859f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 8c66f2b6859f
- verdict: land
- check: unfound_bare_ground_smoke
- remaining: after the bake: each hidden gap whose run does not fit explained, removed gates counted, pictures unfound and found of 105467 n, 18799 e, 13964 w, 9191 s, 13228 n
- source: storage/topics/bugfixing-1224b/review-independent-76.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: does NOT hold at 13228 north and 18799 east: the palisade has an open gap before the way is found (storage/rented/results/probe-look-nb4-1228-1228-083508-3888879/pics/1983_13228n_u.png, 1983_18799e_u.png). Holds at 9191 south, 13964 west; 105467 north as the user decided. Back in work.

## Decisions and evidence

- 2026-12-28, the Bugfixing main session: a hidden face that cuts a gap in a ring always gets something that closes it; 12862 north, the far face of 12855 south, follows the same rule: the miniature's ring stands closed until the way is found (ADR 0504).

## Decisions and evidence

28 Dec, pictures of 12862 judged by the bug fixing session (fix/1983-miniature-1228 @ 68193a15ea): unfound, the palisade ring round the miniature is closed at eye level and from above; found, the gate stands as before. Accepted; to review 110. Baked half: fix/1983-gap-cover-1228 @ 75598f1f24.

## Independent review 2026-12-28 · 68193a15eaa9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 68193a15eaa9
- verdict: hold
- check: gem_stand_smoke
- remaining: hide only when WayRecords.conceals(face): 12998 south and 12864 east are described openly and must keep their gate; a covered:false test; pictures of both; slit of light at 12862
- source: storage/topics/bugfixing-1224b/review-independent-110.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec, client half df3f5f9d48 accepted by Bugfixing on 1983-sheet-after.png (12862 closed fence, 12998 and 12864 keep their described gates); in review 117. The gap covers (fix/1983-gap-cover-1228) wait for a bake.

## Independent review 2026-12-28 · df3f5f9d487a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: df3f5f9d487a
- verdict: land
- check: gem_stand_smoke
- remaining: the covers of hidden ways in other fences wait for a bake (fix/1983-gap-cover-1228)
- source: storage/topics/bugfixing-1224b/review-independent-117.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Note 2026-12-31

31 Dec: the missing bake half is on fix/old-branches-1231 @ 0ba1f83d75 (next bake, step 7s): any hidden face in a ring's gap gets the wall's run. Before the hand-over: proof on the shipped data that no run misses its window, since that now stops the bake. After the bake: pictures of the two places in w-old/findings.md.

## Note 2026-12-31

31 Dec: the run that would stop the bake cannot: off_middle is 0.0 at all gaps of the whole map (w-old/offmiddle.py). Four hidden faces change, not two; two of them have a cover of their wall's own kit today, which the new rule replaces. Pictures of all four in today's world, unfound, are queued (landed-1231/shots2) and decide whether those two keep theirs; then the review.

## Independent review 2026-12-31 · cd93c627b6bf · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: cd93c627b6bf
- verdict: land
- check: test_face_cover.py
- source: <storage>/topics/bugfixing-1230/review-364.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2027-01-01

The user, 1 Jan 2027, on being shown two pictures of the new rock climbs in the game (the rubble heap up out of a cave, the flat-topped rock with a path cut up its side) and asked whether both may go into the next bake as they look: "Oh, that rock looks amazing, put it in!" Branch fix/rock-climbs-b-0101 @ fb44250c25 (review 407: land). Before it lands: the three models go to the store (props) with their provenance rows, and the flat grey slab over the cave's shaft gets a look.

## Note 2027-01-01

The worktree with the three models is gone (FIX.2526). The final models with their .import files are in keep/own-rock-FIX.1983 and storage/topics/bugfixing-1230/o16-rock2/own-rock-copy: copy them to assets/props/own-rock of the worktree that pushes the store. Way_Rock_Face_Holds.glb there was dropped and is not used.
