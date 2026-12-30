---
id: "PERF.310"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Hardening"
verification: {"scenario": "Switch the whole-map view off and on in Bree with an open gate: no door leaf is built again and the switch takes less time than before"}
topic_plan: "self"
fast_check: "layout_exits_smoke"
deep_check: "tools/quick_gate.sh --landing"
stage: "handed-over"
branch: "integration/nonbake-1230d@9438b858913869517b2da520d373187b37c5473d"
worktree: "mume3d-hs-key"
stage_note: "PLEASE LAND: landing gate green on the rented machine, 52 game tests and 29 Python modules"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "Hardening", "machine": "archalpha", "worktree": "mume3d-hs-key", "branch": "integration/nonbake-1230d@9438b858913869517b2da520d373187b37c5473d", "started": "2026-12-30T04:57:53Z"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer", "day": "2026-12-30", "sha": "9438b8589138", "verdict": "land", "check": ["gate_unknown_beyond_smoke"], "measured": "leaves rebuilt per switch 4 before, 0 after; away 12.2 ms before, 4.0 ms after; back 10.2 ms before, 5.3 ms after", "remaining": "none", "source": "storage/tmp/hardening/review-1230-c.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
---

# PERF.310 — Turning the whole-map view on or off in a dense town rebuilds the shut gates' leaves for ways that are not shown
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Switch the whole-map view off and on in Bree with an open gate: no door leaf is built again and the switch takes less time than before.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

Found by the review of MAPEDIT.1768 (@ 2222124ed5): WayObject asks its group whether the hinge side stands each time a way
enters, leaves, shows or hides. Nothing runs per frame. The reviewer estimated, not measured, about 88,000 group visits and
about 60 leaf rebuilds that are never seen when the whole-map view is switched in a dense town. Proposal: skip the stand-in
while the way's own view is hidden, and measure the switch in Bree before and after.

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

## Measured 2026-12-30

Bree, whole-map view switched off and on 9 times at gate 115251:north|115477:south (546 ways, 61 views, 1140 rooms known), headless on the rented machine, one run, before and after in the same job. Leaves rebuilt per switch: before 4 away and 4 back; after 0 and 0. Time of the switch call plus the next two frames, median (most), ms: away 12.2 (14.5) before, 4.0 (7.8) after; back 10.2 (12.7) before, 5.3 (8.7) after. Two idle frames for comparison: 4.4 before, 3.1 after, so part of the difference is run-to-run load. Before = way_object.gd of 352c23dcf0; after = d9d92f4628 on fix/hardening-older-1230. Not measured with a GPU renderer.

## Independent review 2026-12-30 · 9438b8589138 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 9438b8589138
- verdict: land
- check: gate_unknown_beyond_smoke
- measured: leaves rebuilt per switch 4 before, 0 after; away 12.2 ms before, 4.0 ms after; back 10.2 ms before, 5.3 ms after
- remaining: none
- source: storage/tmp/hardening/review-1230-c.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
