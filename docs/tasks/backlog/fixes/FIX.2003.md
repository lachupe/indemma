---
id: "FIX.2003"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "774 north shows no black wedge"}
topic_plan: "self"
fast_check: "a red test at the cause"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "aa7b07fcffd1", "verdict": "land", "check": ["instance_surround_smoke"], "remaining": "By day, one great cavern with a mouth: the apron may show a seam beside the now lit hill. 774 at night, and one roofed room that sees outside.", "source": "storage/topics/bugfixing-1224b/review-independent-92.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1228d@aa6f7ab4b59f7ad8b84d6cd4138fad8060a0af29"
worktree: "mume3d-bf-1997"
stage_note: "Landing gate PASSED in 240 s on the rented machine, 28 Dec, on main 6bd69ee953. No bake. Independent review: land."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1997", "branch": "fix/bugfixing-nobake-1228d@aa6f7ab4b59f7ad8b84d6cd4138fad8060a0af29", "started": "2026-12-28T07:13:38Z"}
---

# FIX.2003 — Room 774 north: a black wedge stands between the sky and the valley seen through the doorway
## Goal and scope

Request: a black wedge between the sky and the valley, seen from 774 through the north doorway.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- What draws the wedge is named by a run with layers hidden.
- 774 north shows sky and land that meet; the strip at 545 north is explained.
- Every other room with the same cause is counted.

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

## Found 2026-12-27 (FIX.1909 pictures)

From room 774 (mine gate room), looking north through the doorway: a near-black V-shaped wedge lies between the sky and the green valley. It is on plain origin/main 7f21d64c93 too and unchanged on FIX.1909 @ 230bb07302 (pixel 25,31,38 before and after the sky's below-horizon colour was changed there, so it is not that dome colour; what draws it was not traced). Pictures: <storage>/bugfix-1226/1909-final/b774n_day.png and today/b774n_today.png. Also seen at 545 north on the FIX.1909 branch: a narrow strip of sky colour between the doorstep and the near edge of the flat plain, where no ground is drawn (it was dark before). No fix made.

## Independent review 2026-12-28 · aa7b07fcffd1 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: aa7b07fcffd1
- verdict: land
- check: instance_surround_smoke
- remaining: By day, one great cavern with a mouth: the apron may show a seam beside the now lit hill. 774 at night, and one roofed room that sees outside.
- source: storage/topics/bugfixing-1224b/review-independent-92.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec: before and after pictures accepted (774 north: the black hill is lit rock). Own commits cherry-picked to fix/bugfixing-nobake-1228c @ 01b4ab4b00. Review 92: LAND. The joint branch is not gated yet; it waits for FIX.1956 and FIX.2012 so that one gate serves all.
