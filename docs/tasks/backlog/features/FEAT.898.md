---
id: "FEAT.898"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Moria Crossroads"
verification: {"scenario": "15 High views from the four approaches and gathering floor with 12, 24 and 36 figures including rest. Pier visibility and passage clearances checked."}
topic_plan: "docs/plan/moria-junctions.md"
fast_check: "tests/crossroads_smoke.gd"
deep_check: "15 Godot captures at five stops, verify counts, poses, sight and floor"
implementers: ["01a2bd47-5ffd-7e30-b947-3a9dff311031", "Moria Crossroads"]
stage: "in-progress"
branch: "feat/moria-crossroads-1229"
worktree: "mume3d-crossroads-1229"
stage_note: "Isolated High camera stage, no live character or map topology changes."
assignment: {"session": "01a2bd47-5ffd-7e30-b947-3a9dff311031", "name": "Moria Crossroads", "machine": "archalpha", "worktree": "mume3d-crossroads-1229", "branch": "feat/moria-crossroads-1229", "started": "2026-12-29T10:35:55Z"}
---

# FEAT.898 — Moria Cavern Crossroads 34322 | playable gathering floor, Long Stair sightlines and five High views
## Goal and scope

The user on 29 December 2026 asked for a gathering floor beside the Long Stair. See User direction below. Implement and measure a full-scale playable layout trial. Preserve room 34322 and its exits, the High preset and the existing map. The trial owns no new game facts. Follow ADRs 0567, 0583 and 0589.

## Acceptance

- Both road rims see the common gathering stop with real piers in place. The former pier line obstructs both. Check approaches and safe floor at all crowd sizes.
- Use the normal High camera at both ends of Durin’s Way, from the Long Stair, from the upper stair, and on the gathering floor.
- Show those five views with 12, 24 and 36 player figures including resting figures. Keep the same five viewpoints and verify counts, footing and space to pass.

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

## User direction

This is one of the central places for all players, safe room where they can rest, chat and prepare for battles. This should be quite perfect, honestly. And the room should likely provide more space for players too. I like the concept, but possibly the playable area should be a bit more next to the staircase? Yes, let Claude implement it. Resolve the pier issue and let me see the Crossroads from all four approaches and from the gathering area itself, with 12, 24 and 36 players, some resting. Normal game camera.

## Crossroads crowd study, 29 December

Preview only 4f02d1a4fc. 225 smoke checks, 15 High captures in storage/moria-long-stair-1229/shots/c3. Compare trial/Crossroads.html. Moved north pier pair clears both rim views. At 36 retain 3 m aisle, but stacked labels, tight groups, partial small stair framing and eye-level road blind stretch remain. World files supplemented locally from main. Do not land before map integration and review fixes.

## Note 2026-12-30

The user, 30 December, on the Gate and Crossroads pictures: "You have brand new halls, yellowish (is this correct?) and lights in the walls, working and functional. But moria is abandoned orc inhabited place. Who does the lights? Who fixes the things? It should be dirty, dark, covered with dust and may be a little cobwebs. (very little, dust is better) I mean figuratively, not extactly do this". Then: "What you do right now is the brand new look, and it looks great." Section 'Age over the good work' in docs/plan/moria-design.md.
