---
id: "FIX.2013"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
review: {"reviewer": "Opus reviewer a7591bb8ecd19a129 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "a4b0941020df", "verdict": "land", "check": ["edge_faces_discovery_smoke", "architecture_smoke", "instance_surround_smoke"], "source": "storage/topics/performance-check-1226/review-2013.md (round 1 HOLD on b92713c919, round 2 LAND)", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"}
---

# FIX.2013 — Building rooms: a value turns empty between check and use on a worker thread (town_sides_smoke fails now and then)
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

## Note 2026-12-27

Evidence (2026-12-27, arch, logs in <storage>/topics/performance-check-1226/town-sides/): town_sides_smoke failed in 2 of 6 runs of fix/agy-e-batch (51d2e6911a and later tips) with "Nonexistent function 'discovering' in base 'Nil'" at map_catalogue.gd:95, on a worker thread from RoomFill.faces_of, both times just after "Building Bree" (show("117094") / show("120219")). On plain main 27155dae67 1 of 2 runs failed with another error: Nil assigned to PackedVector3Array at way_looks.gd:695 (GpuReadback.arrays gave no vertices) from growth_look.gd:168, on the main thread. Possible cause, not proven: DiscoveryPolicy.of writes catalogue.discovery under discovery_lock, but MapCatalogue reads it without the lock; the smoke configures the policy at its start, so who writes later is open. The two errors may have two causes. Acceptance: the cause is named and removed at its source, no retry and no guard that hides it.

## Note 2026-12-27

Fix on fix/2013-value-empty-1227 @ b92713c919 found both causes (SecretsHidden swapped the live discovery field; InstanceSurround made meshes on workers when headless). Independent review 2026-12-27: REWORK, in <storage>/topics/performance-check-1226/review-2013.md; rework runs. Still unexplained: town_sides_smoke once failed on main with '3902 Gate in the Palisade (door) west is built' (town_sides_smoke.gd:76), no script error.

## Note 2026-12-27

Reworked @ a4b0941020: door questions pass all_known and read the room table, no swap and no copy of the catalogue; GDScript SecretsHidden deleted; the rule also scans tools/found_gd and tests. Second review and landing gate run. The third failure of town_sides_smoke is FIX.2028.

## Independent review 2026-12-27 · a4b0941020df · Opus reviewer a7591bb8ecd19a129 (independent, read only)

- reviewer: Opus reviewer a7591bb8ecd19a129 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: a4b0941020df
- verdict: land
- check: edge_faces_discovery_smoke, architecture_smoke, instance_surround_smoke
- source: storage/topics/performance-check-1226/review-2013.md (round 1 HOLD on b92713c919, round 2 LAND)
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Note 2026-12-27

Review round 2, two low notes for the next change of these tests: the discovery rule's exception is too wide (exempt explorer_root.gd by path; subscript writes pass too), and edge_faces_discovery_smoke covers one named hidden door only. Split off: FIX.2028. The bake's Python SecretsHidden still swaps its field; bake/edges and bake/shared start no threads that could read it (searched 2026-12-27).
