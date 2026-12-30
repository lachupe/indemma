---
id: "FIX.2138"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in the running game"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "f71f9a698711", "verdict": "land", "check": ["place_cover_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-189.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1230f@4d0272e392fdb1261bbb9731551764efd92cf405"
worktree: "mume3d-bf-2138"
stage_note: "User's yes to the look on 2026-12-30 (\"Land\"). Review 189 LAND. Gate passed. Rest, not held: two unexplained frames of 18 to 21 ms at 7556; shimmer in motion not seen; a neighbour leaving the window between set-up and reads is not noted again."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2138", "branch": "fix/bugfixing-nobake-1230f@4d0272e392fdb1261bbb9731551764efd92cf405", "started": "2026-12-30T16:11:29Z"}
---

# FIX.2138 — Frost lies as pale translucent discs cut by the ground's facets
## Goal and scope

Request: seen on 27 and 28 Dec 2026 while working on FIX.2042, not reported by a player.
Outcome: ground whose words name frost or rime looks frosted, without flat blobs.
Cause: the frost cover family (src/runtime/world/place_cover.gd) lays translucent discs 2.2 to 4.2 units across; the ground's facets cut them along hard edges. Plain at 7556 (Barren Plain, white blobs on sand), slight at 119235 and 119244.
Suggestion: a scatter of small cool flecks seated on the ground, with the scatter PlaceCover already has.
Constraints: it changes every frost cover in the game, so the user sees before and after pictures before it lands. FIX.2042 took the cover off 16 cave rooms whose floor already is ice.
Pictures of today: storage/topics/bugfixing-1224b/seen-2042/frost-today.png

## Acceptance

- 7556, 119235 and 119244 show frost with no disc and no hard cut edge, by day and by lamp light.
- Frame time and draw calls do not rise in a view full of frost.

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

28 Dec: flecks instead of discs on fix/2138-frost-flecks-1228 @ f1a5ece0e4, judged good by the bug fixing session (no blob, no cut edge, day and dusk; weak in tall grass, 7961, and only at close range). Sheets 2138-sheet.png, 2138-short.png. The user decides; then review, merge main, batch.

## Decisions and evidence

28 Dec, correction by the bug fixing session after seeing 2138-short.png enlarged: the flecks near the eye read as cut paper triangles in round patches, so NOT good yet and not shown to the user for a decision. Next round: a speckled rime patch that follows the ground, no round outline.

## Decisions and evidence

30 Dec, judged by Bugfixing on 2138-rime-sheet.png: HOLD. The pale discs are gone, but the flecks read as white confetti strewn on the ground, not as frost; at dusk in the ice cave they turn tan. Wanted: fine, thin, uneven rime with soft edges, close to the ground's own light. Also missing: its warm_kinds.json entry, frame time.

## Independent review 2026-12-30 · 70cf090f8af8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 70cf090f8af8
- verdict: hold
- check: place_cover_smoke
- source: storage/topics/bugfixing-1224b/review-independent-187.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-30 · f71f9a698711 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: f71f9a698711
- verdict: land
- check: place_cover_smoke
- source: storage/topics/bugfixing-1224b/review-independent-189.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
