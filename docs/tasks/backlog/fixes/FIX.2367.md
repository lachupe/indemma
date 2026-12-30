---
id: "FIX.2367"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "cbb89015e941 2026-12-30"
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97", "Bake (29a42101-26b3-5da6-908d-7615aaec9d97)"]
review: {"reviewer": "Opus reviewer a6b6b4893fa54d056 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "cbb89015e9", "verdict": "land", "check": ["town_sides_smoke"], "source": "storage/topics/bugfixing-1230/review-300.md", "landed": "cbb89015e941 2026-12-30", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-30"
---

# FIX.2367 — Tharbad: a city side stays walled beside unclaimed ground (town_sides red)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

2026-12-30: 5d8136bda2 does not fix it (town_sides_smoke still 3). The baked edge records of 11535 E, 11574 S, 11575 S are kind stone with no town_side; bake/edges/accents.py closure() drops the flag, so open_to_unclaimed opens them. Proposed: record town_side there (bake from the edges step), after checking kit_face.py and checks.py readers. Do not land as is.

## Note 2026-12-30

Supersedes the earlier note: fixed at cbb89015e9 (closure() records town_side; shell_facts keeps such a side walled). Needs the bake from the edges step. Proof: closures recomputed on a copy of the indemma-landing store: 120228 records, 191 gain only town_side, 4 differ for another reason (room 2201, rock to stone). town_sides_smoke with those 191 flags injected: side check passes; lid and East Gate checks still fail. Runtime walls 11 sides: 11535 E, 11574 S, 11575 S, and also 11513 N, 11517 E, 11520 S, 3779 N, 8043 W, 104152 N, 120170 E and W. No full edges step or gate run.

## Decisions and evidence

30 Dec, measured on main a4ff71d72f, rented run main-1230-084650-1136930: green: town_sides_smoke, 74 checks. Left: an independent review that the check still means the same and that the place is cured.

## Independent review 2026-12-30 · cbb89015e9 · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: cbb89015e9
- verdict: land
- check: town_sides_smoke
- source: storage/topics/bugfixing-1230/review-300.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2026-12-30 · cbb89015e9 · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: cbb89015e9
- verdict: land
- check: town_sides_smoke
- source: storage/topics/bugfixing-1230/review-300.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
