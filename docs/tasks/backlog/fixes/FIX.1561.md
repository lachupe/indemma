---
id: "FIX.1561"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["study agent ac80037c"]
landed: "8be2462e0f19 2026-12-23"
review: {"reviewer": "Bake session d869c508, read the diff and ran it on the landed world", "model": "Opus", "day": "2026-12-23", "sha": "8be2462e0f", "verdict": "land", "check": ["test_way_window_gates.py"], "source": "<storage>/bake-review-1221/checks/morning/LEAVES-1561.md", "topic": {}, "recorded_by": "d869c508-761f-535d-9205-e0d6efccbc04", "landed": "8be2462e0f19 2026-12-23"}
closed: "2026-12-23"
---

# FIX.1561 — Twenty door leaves on house models stand 4 to 18 cm beside their doorway on the world landed on 23 December (test_way_window_gates is red on main)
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

## Note 2026-12-23

Cause: since 74d760c5b5 the leaf hangs by window.near in a doorway centred in the kit wall; the test measured from the side's line. The baked data is right, the test was outdated: all 20 offsets are depth through the wall, 0.0 along it; leaf face and drawn jamb agree within 0.0006. Test only, no bake. Still red for the old near rule, near = 0 and a leaf 0.05 sideways. Not seen in a picture; 21052 and 21107 are thickets whose drawing ignores near. Evidence: <storage>/bake-review-1221/checks/morning/LEAVES-1561.md

## Independent review 2026-12-23 · 8be2462e0f · Bake session d869c508, read the diff and ran it on the landed world

- reviewer: Bake session d869c508, read the diff and ran it on the landed world
- model: Opus
- day: 2026-12-23
- sha: 8be2462e0f
- verdict: land
- check: test_way_window_gates.py
- source: <storage>/bake-review-1221/checks/morning/LEAVES-1561.md
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04
