---
id: "FIX.2234"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "The acceptance bullets hold in the named test and count"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "083f34b1f797", "verdict": "land", "check": ["house_parts_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-153.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458"
worktree: "mume3d-bf-2251"
stage_note: "no bake, reviewed LAND, gate PASSED 17/17 + 12 Python"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2251", "branch": "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458", "started": "2026-12-29T11:48:06Z"}
---

# FIX.2234 — A hobbit cottage is sometimes drawn as its old boulder model instead of the house kit's green roofed one
## Goal and scope

Request: found 2026-12-28 by the Improving visuals track; no words of the user.
Outcome: the house kit's cottage is drawn in every start; the old boulder model never stands in its place by chance of loading order.
Depends on: none
Constraints: the cause is cured, not one house; no baked output is edited by hand

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 1882 looking at the Pawn Shop (space:house-110144) the kit cottage stands in ten starts of ten, and the reason the plan was refused is named.
- Every place where a kit house may fall back to its old model by load order is counted; none is left.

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

## Note 2026-12-28

Seen at 1882 looking at the Pawn Shop (space:house-110144, front 1881 south), Full preset, orbit 90 0.25 36. Same code and world, one start apart: main 98a5503365 drew the old model (Hobbit_Stone_Cottage.glb) in one start and the kit cottage in two; fix/2191-level-error drew the old model in three starts and the kit cottage in one. So it is chance at load, not a data difference; once wrong it stays wrong for the whole run (21 pictures). Suspect: HouseKitCrown.build_portal returns false (portal_fits, WayRecords.side_row or mouth_seats not ready when PortalIcon builds) and PortalIcon then falls through to the model without a message. Not proven. Pictures: <storage>/trees794/eight/again.jpg, runs in <storage>/trees794/eight/arch/. Views: cottage.views beside them.

## Note 2026-12-28

Correction of the counts: main drew the kit cottage in three starts, not two (rented Full, laptop settings here, Full here) and the old model in one (Full here); the branch drew the old model in all three Full starts here and the kit cottage with laptop settings. So the old model has only been seen with Full on the desktop, four of five starts, and main does it too.

## Independent review 2026-12-29 · 083f34b1f797 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 083f34b1f797
- verdict: land
- check: house_parts_smoke
- source: storage/topics/bugfixing-1224b/review-independent-153.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

29 Dec: three cold starts of the view at 1882 draw the green-roofed house (2234-sheet.png). The bad order itself is proven by the forced case in house_parts_smoke, not by the pictures.
