---
id: "FIX.1956"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "A holed or half gone roof shows the sky inside"}
topic_plan: "self"
fast_check: "roofless_ceiling_smoke"
deep_check: "views before and after"
landed: "9af70f2a067b 2026-12-28"
closed: "2026-12-28"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-bake-1229k@e54702266c1d35946b26b29a1982da910069d18c"
worktree: "mume3d-bf-1776"
stage_note: "trial bake and gate passed on the same tree; bake 13:00"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1776", "branch": "fix/bugfixing-bake-1229k@e54702266c1d35946b26b29a1982da910069d18c", "started": "2026-12-29T09:01:17Z"}
---

# FIX.1956 — Seen from inside, a roof with holes or half gone still has a whole ceiling (23 rooms)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A room whose words say its roof is holed or half gone shows the sky through it, from inside; a room with a whole roof keeps its ceiling.
- The 23 rooms are read one by one: holed, half gone, or whole after all; the rule asks the roof's state, no room list.
- Light and shade agree with what is drawn.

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

## Origin, 2026-12-26

Rest of FIX.1947 (1947-findings.md has the ids: 14 holed, 9 half). The cuts of the house roofs are outside geometry only (tools/house_lab/broken_roof.py). 106417 is FIX.1670 of another session. A new look: show the user a picture before landing.

## Independent review 2026-12-27 · 1d387f54c123 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 1d387f54c123
- verdict: land
- check: roofless_ceiling_smoke
- remaining: the user sees the picture first; four model houses are FIX.2011
- source: storage/topics/bugfixing-1224b/review-independent-61.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

The user, 2026-12-27, on seen-1956-sheet.png: "The plans look right. The stone covered plans do not". Read as planks: the broken timber roofs (119035, 108324, 825, 121511, 3858) are accepted; the stone vault (116457) is not, it breaks in straight rows like boards. The timber part lands; until the stone breaks like masonry a vault keeps its whole ceiling, and new pictures of it go to the user.

## Independent review 2026-12-27 · aff6caefe67c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: aff6caefe67c
- verdict: land
- check: roofless_ceiling_smoke
- remaining: the stone vault (116457) breaks like masonry and the user accepts its picture; its daylight under a whole vault
- source: storage/topics/bugfixing-1224b/review-independent-81.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec: the lone stones on the wall tops came from a minimum rib length forced in held_runs; removed at b354c4be47 with a red test. Pictures accepted by the Bugfixing session, the user has not seen them yet. Branch fix/1956-broken-vault-1227 @ 911f53ae06, gate passed (954 s). Lands as a squash after fix/bugfixing-laptop-1227m; review 95 asked.

## Independent review 2026-12-28 · 911f53ae062a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 911f53ae062a
- verdict: land
- check: roofless_ceiling_smoke
- remaining: The user's look at the stone vault picture; the landing after fix/bugfixing-laptop-1227m.
- source: storage/topics/bugfixing-1224b/review-independent-95.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec, the user on the redone stone vaults (seen-1956-stone-sheet.png): "Looks ok now. Even though it is now quite clear how this ceiling bricks hold in the first place, but ok". Accepted; joins the next bake batch.

## Independent review 2026-12-28 · 9af70f2a067b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 9af70f2a067b
- verdict: land
- check: roofless_ceiling_smoke
- source: storage/topics/bugfixing-1224b/review-independent-106.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737


## Answer 2026-12-28

The question: Do the holed and half-gone roofs look right in seen-1956-sheet.png?

The user's words (tools/accept.py, chat):

> The plans look right. The stone covered plans do not (27 Dec). On the redone stone vaults, 28 Dec: Looks ok now. Even though it is now quite clear how this ceiling bricks hold in the first place, but ok

## Independent review 2026-12-28 · 9af70f2a067b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 9af70f2a067b
- verdict: land
- check: roofless_ceiling_smoke
- source: storage/topics/bugfixing-1224b/review-independent-106.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 1b3a1ecfb6bd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1b3a1ecfb6bd
- verdict: land
- check: roofless_ceiling_smoke
- source: storage/topics/bugfixing-1224b/review-independent-111.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
