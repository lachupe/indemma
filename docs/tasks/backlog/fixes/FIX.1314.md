---
id: "FIX.1314"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "From below, the ways up into the tree spaces read as the tree (trunk, branches, platform), with no rock-mass rim"}
topic_plan: "self"
fast_check: "open_air_climb rule test: a way up into a tree space never builds the rock-mass rim"
deep_check: "captures of the three tree spaces from below on arch"
landed: "8713ab3dc997 2026-12-21"
implementers: ["60a59fa4", "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "Laptop stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 01", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["open_air_climb_smoke", "test_aloft_tree.py"], "source": "storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "8713ab3dc997 2026-12-21", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1314 — A climb up into tree branches draws FIX.1000's rock-mass rim: tree spaces 21382, 6109, 110881
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A way up into a tree space (21382, 6109, 110881 and every other space the tree reading names) never draws the rock-mass rim: seen from below it reads as the tree (trunk, branches, platform per FIX.903 and FIX.1120).
- Open-air climbs onto rock keep FIX.1000's rock rim, and stone and wood keep FIX.1252's material rule.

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

## Found 2026-12-20 (Laptop stabilization, from the FIX.1000 UNCHANGED investigation)
- FIX.1000 (landed 25fad6c085) makes the shaft rim of a way up under open sky one massive rock whose top is the landing
  (`PortalIcon.build_shaft_rim`, `Mesher.rock_mass`). A probe of every LocalSpaceRoot entered upward (arch
  `<storage>/fix1000-unchanged/`) found 7 changed spaces, among them three tree spaces: 21382 "on the branches of the tree",
  6109 "top of a webbed tree", 110881 "upon the branches of fir trees". A climb into tree branches should read as the
  tree (trunk, branches, a platform: FIX.903 "Trunk with its door", FIX.1120 tree platform), not a rock mass.
- Root cause to check: `WayMouth.rock_faced` / the open-air rule decides rock for any up way under open sky without asking
  whether the far space is a tree; the tree reading (TreeSpecies, the tree-platform model) is not consulted.
- Acceptance: a way up into a tree space never draws the rock-mass rim; rule test over the tree spaces' kinds, pictures of
  the three spaces from below.

Capture rooms: 21382, 6109, 110881

## Note 2026-12-21

The user, 2026-12-21: 'If images are ready - render it and wire' / 'Use codex on arch and simplier model.' The source picture is rendered with the local Codex CLI on arch (keep/image-batches/2026-12-21-tree-platform-inbox/001-tree-platform-eriador.png, verdict ok). A worker agent of Laptop stabilization is making building:tree-platform-eriador with Meshy t2.5 at about 3000 faces (about 15 credits) and wiring it for lone rooms up a tree and tree-space rims, on branch models/tree-platform-1221.

## Note 2026-12-21

The user, 2026-12-21, asked whether the webbed-tree (6109) and fir (110881) tree spaces should keep the oak tree-platform model: "Keep oak for now". The oak stays for every lone room up a tree; species-specific tree models are a later decision.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 01

- reviewer: Stabilize evidence review, Sonnet worker list 01
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: open_air_climb_smoke, test_aloft_tree.py
- source: storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
