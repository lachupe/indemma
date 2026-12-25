---
id: "FIX.1572"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "roofless-temple:8015:orbit:0:0.9:40 shows the white tile slopes with no dark wedges"}
topic_plan: "self"
fast_check: "hard_edges_smoke, elven_roof_smoke, tests/test_meshy_install.py"
deep_check: "picture check in the next capture round"
landed: "cfe57df2bee4 2026-12-24"
landed_work: "b5c060398d0a"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
review: {"reviewer": "claude-1221", "day": "2026-12-25", "sha": "75eaca60e2", "verdict": "land", "check": ["test_roof_pieces.py"], "source": "storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md", "landed": "cfe57df2bee4 2026-12-24", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
closed: "2026-12-25"
---

# FIX.1572 — Elven hipped roofs: long dark streaks across the south slopes (8015 and the row north of it)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The white tile slopes of the hipped roofs round 8015 show even tile courses from every side, with no dark wedge.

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

## Cause

Drawn by MapRoof.build_kit_roof() with the piece rv1129_roof_square (Rivendell_Roof_Square.glb). The normals stored in the model are averaged over the hard steps between the tile courses: 45% of its area has a corner over 60 degrees off its face, 33% one that faces away, so lit slopes break into long dark wedges, on all four sides. A software render with the stored normals gives the same streaks; with normals made from the faces (40 degree crease) they go. Second cause: triangles missing from several tile courses, through which the underside shows. Cure at the mesh maker: HardEdges, by the keys crease and lined on the piece. No bake.

## Cause

Correction: most tiles that looked missing are there but wound inside out, and the normals were averaged across hard edges; only a few triangles were truly missing. Cured in the five rv1129 models by the install (tools/meshy_kit/close_gaps.py, weld and angle 40), not at load. Room 8056 wears the same rv1129_roof_square. The props pack must be pushed before the cure is seen.

## Closing review 2026-12-25

Correction: the fast check named hard_edges_smoke, deleted by cfe57df2be; the guard is tests/test_roof_pieces.py (fast_check field left as it was on the landed record). Condition met: main's props pack (store.json sha 7ac2742761, manifest at store 13505346) holds the five cured rv1129 roof models; the guard metrics pass on all five from main's assets (away-share at most 0.00017 below 0.001, hole share at most 0.00569 below 0.01). Pictures: v8056-play and v8015-play show even courses on the four slopes, no wedges. Review: storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md

## Independent review 2026-12-25 · 75eaca60e2 · claude-1221

- reviewer: claude-1221
- day: 2026-12-25
- sha: 75eaca60e2
- verdict: land
- check: test_roof_pieces.py
- source: storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a
