---
id: "FIX.2006"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "before and after pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "ce598bf08a0b", "verdict": "land", "check": ["foliage_clear_rules_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-117.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
stage: "baking"
branch: "fix/2006-trunk-gap-1228"
worktree: "mume3d-bf-1770"
stage_note: "package nb9"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1770", "branch": "fix/2006-trunk-gap-1228", "started": "2026-12-28T11:00:31Z"}
---

# FIX.2006 — A tree trunk shows a gap from afar at Lhun Street (104477)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The tree in the far view of 104477 stands on a whole trunk: camera pose -38.92:9.85:683.6, heading 39.7, pitch 14.3, `#size 320x200`, `#hour 9`.
- Seen in the pictures of FIX.1987, before and after its cure alike (storage/topics/bugfixing-1224b/seen-1987/sheet.png, right column).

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

28 Dec, sheets judged by the bug fixing session (2006-sheet.png, 2006-sheet-wooded.png, fix/2006-trunk-gap-1228 @ 9a80aea493): accepted. In the ticket's view the trunk stands whole with its shadow. Cause: the leaves' see-through cone (radius 6) cut the trunk too; wood now takes the props' cone (1.6). Side effect: near the figure a trunk stays standing where its crown is cut away (17328 from above); the figure stays in sight. Next: merge main, review, batch 1228h.

## Independent review 2026-12-28 · 9a80aea49379 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 9a80aea49379
- verdict: hold
- check: foliage_clear_rules_smoke
- remaining: dead trees count as leaves and keep the wide cone; no count over the map
- source: storage/topics/bugfixing-1224b/review-independent-113.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec, 5ff6683d92 (dead trees are wood) accepted by Bugfixing on 2006-sheet-dead-tree.png, in review 116. Living trees whose trunk and leaves are one surface (about 116,600) keep the wide cone and are outside this ticket.

## Independent review 2026-12-28 · 5ff6683d924f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 5ff6683d924f
- verdict: land
- check: foliage_clear_rules_smoke
- source: storage/topics/bugfixing-1224b/review-independent-116.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec, correction from review 116: the note above is wrong about living trees. In the full kit TreeFoliage swaps in split crowns for 18 models (the ticket's pine among them), whose trunk is its own wood surface, so 116,645 is only an upper limit of trees that keep the wide cone. The light kit does keep it. Joined fix/bugfixing-nobake-1228h.

## Decisions and evidence

28 Dec: in fix/bugfixing-nobake-1228h as 5f-squash of 5ff6683d92, plus ce598bf08a (the scaled leaf cone moved into sight_cone.gdshaderinc; meant to change nothing). Rented run at ce598bf08a: 5 of 5, no shader error in the logs. ce598bf08a itself is not reviewed yet.

## Independent review 2026-12-28 · ce598bf08a0b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: ce598bf08a0b
- verdict: land
- check: foliage_clear_rules_smoke
- source: storage/topics/bugfixing-1224b/review-independent-117.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
