---
id: "FIX.1341"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At 21424 south and 21429 north the shut leaf fills its frame on both sides, opens clear and blocks when shut"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "A bake check fails where a doored way's window centre misses the shared stretch or its kit entrance by 3 cm or more"
deep_check: "All doored rows: the 11 rows and 17 faces in diagnose-1327.md corrected, 117961 north keeps its fitting leaf, every other window unchanged"
landed: "46f4bbca5922 2026-12-22"
landed_work: "30683499c716"
implementers: ["91013d92-6920-40ba-89b2-c14c56704d00", "House kit"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_edges_sides.py", "test_way_window_gates.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "46f4bbca5922 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1341 — A door between two offset rooms hangs beside its frame: its window is centred on one cell, not on the stretch the rooms share (Shabby Stone Well 21424 south)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The window of a doored way sits on the middle of the stretch both rooms share, whoever draws the leaf. One rule in `bake/edges/way_sides.py`; `face_of()` no longer decides it alone.
- 117961 north | 117966 south keeps its leaf in its frame. Its gate is itself off the shared middle: settle that first.
- A bake check over every doored row, with no list of rooms.

Found with FIX.1327, 2026-12-21: `<storage>/topics/feat-633/review-43/claude-1221/diagnose-1327.md` and `laptop-1327/`.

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

## Note 2026-12-21

Independent review 2026-12-21: LAND (storage topics/feat-633/review-43/claude-1221/review-goal1.md). Waits for the shared bake and its runs.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_edges_sides.py, test_way_window_gates.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
