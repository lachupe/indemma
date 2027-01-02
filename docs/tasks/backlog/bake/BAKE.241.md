---
id: "BAKE.241"
kind: "bake"
status: "needs-verification"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["ff77d8ed-d1ad-58d4-92e5-1f90847e2494"]
landed: "2d412c348099 2027-01-02"
review: {"reviewer": "fresh-reviewer-1231", "model": "Claude Opus", "day": "2026-12-31", "sha": "3c3c8b0ace", "verdict": "land", "check": ["test_planes_keep.py", "test_planes_tiles.py", "test_constraint_pieces.py", "test_stage_folder.py", "test_socket_bed.py"], "source": "<storage>/bake-improve-1230/review/VERDICT-FINAL-1231.md", "topic": {}, "recorded_by": "ff77d8ed-d1ad-58d4-92e5-1f90847e2494", "landed": "2d412c348099 2027-01-02"}
stage: "live"
stage_note: "Missing to close: a review of what landed (41 commit(s) with changes after the judged 3c3c8b0ace)"
---

# BAKE.241 — Land step (5): one line of land_hand.json makes every tile again, and with all pieces kept the planes stage still takes 133 s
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

## Scope 2026-12-30

Request: as BAKE.240. Measured: 20261230-030323-world/step5.log remade all planes tiles 'for data: data/overlays/land_hand.json'; 20261230-040339-world/step5.log kept all pieces (banks 16/16, mouths 292/292, decks_banks 16/16) and planes_faces_stage still took 132.6 s on one core, the step 320 s. What is left of BAKE.120. Built together with BAKE.153 (rows 5p, 5j) and BAKE.224 (constraints built twice). Acceptance: (1) one changed line of land_hand.json remakes only the tiles it reaches; (2) unchanged inputs skip the half of the step they feed; (3) equal bytes; (4) laps printed.

## Review 2026-12-30

Independent review of e33066cd0d: no stale land found; every list of land_hand.json is in the key of each piece that uses it. One red test, repaired in 1c6b836f84 (the test's scratch lay inside its world folder). Found beside it: BAKE.246, BAKE.247. Only walks and summits were run by the builder; the other lists were judged by reading.

## Independent review 2026-12-31 · 3c3c8b0ace · fresh-reviewer-1231

- reviewer: fresh-reviewer-1231
- model: Claude Opus
- day: 2026-12-31
- sha: 3c3c8b0ace
- verdict: land
- check: test_planes_keep.py, test_planes_tiles.py, test_constraint_pieces.py, test_stage_folder.py, test_socket_bed.py
- source: <storage>/bake-improve-1230/review/VERDICT-FINAL-1231.md
- recorded_by: ff77d8ed-d1ad-58d4-92e5-1f90847e2494
