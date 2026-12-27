---
id: "FIX.2013"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Performance"
review: {"reviewer": "Opus reviewer a7591bb8ecd19a129 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "a4b0941020df", "verdict": "land", "check": ["edge_faces_discovery_smoke", "architecture_smoke", "instance_surround_smoke"], "source": "storage/topics/performance-check-1226/review-2013.md (round 1 HOLD on b92713c919, round 2 LAND)", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"}
verification: {"test": "edge_faces_discovery_smoke, architecture_smoke and instance_surround_smoke pass"}
topic_plan: "self"
fast_check: "edge_faces_discovery_smoke"
deep_check: "landing gate with town_sides_smoke"
implementers: ["Performance", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"]
stage: "handed-over"
branch: "fix/2013-value-empty-1227@433024820b7e93818acedee59bed21c55aa9788a"
worktree: "mume3d"
stage_note: "Gate 9/9 on this SHA (cached from a4b0941020, the reviewed commit with the same tree), 19 Python modules, handover_check ok. Last commit is empty: written reasons for the bake twins. Runtime code only, no bake."
assignment: {"session": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "name": "Performance", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/2013-value-empty-1227@433024820b7e93818acedee59bed21c55aa9788a", "started": "2026-12-27T08:00:12Z"}
---

# FIX.2013 — Building rooms: a value turns empty between check and use on a worker thread (town_sides_smoke fails now and then)
## Goal and scope

Found by the landing gates of 2026-12-27, not a user request: town_sides_smoke fails now and then with a value that is
empty between check and use while rooms are built, and with "Parameter m is null" in the headless renderer.
Outcome: asking the map with every way known never changes the live map; headless runs make surround meshes on the main thread.
Exclusions: no change to what the player sees and none to the bake.
Constraints: ADR 0212 (one fact, one writer); the door rules keep their bake twins (`Mirror-checked:` lines in the last commit).

## Acceptance

- LandAsk.edge_look never swaps the discovery policy of the live catalogue; a policy that hides everything is asked 0 times.
- The 4318 door sides of the map give the same looks as before, at the same speed.
- The edge face, architecture and instance surround tests pass.

## Validation

edge_faces_discovery_smoke, architecture_smoke and instance_surround_smoke hold the fix. The whole-map comparison
(4318 sides, same answers, 2566 ms against 2607 ms) was a bench outside the repository, so a later caller that drops the
argument in words_look, hidden_look, palisade_gate or door_entry would not be caught by a test (review, open point b).

## Decisions and evidence

- Cause 1: SecretsHidden.known set `catalogue.discovery = null` on the live catalogue while workers read it. Now an argument.
- Cause 2: SurroundMesh.make_all makes meshes off the main thread, which the headless renderer cannot do.
- Rejected: a second catalogue. It put a stale sky rule in the shared cache and was 23 times slower.
- Findings and review: <storage>/topics/performance-check-1226/fix-2013.md and review-2013.md.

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

## Note 2026-12-27

Queued by the coordinator for the no-bake landing after the second bake. After landing: ticket_review.py attribute FIX.2013 --session="Performance worker (ed1e9ec8)".
