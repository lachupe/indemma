---
id: "PERF.252"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Check repeated sightings and description queries against original data and signal behavior. Compare work before and after without disk or rendering."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare changed signals, labels, aliases, descriptions, record snapshots and update notices on repeat sightings."
deep_check: "Measure repeated NPC observations and description checks on both held and changed data. Preserve saves and capture behavior."
review: {"reviewer": "review252", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "45d2a29efedd", "verdict": "land", "check": ["mobs_smoke", "examine_marks_smoke", "mob_notes_smoke", "keeper_card_smoke"], "measured": "200 unchanged sighting comparisons on Arch, JSON 10260 us and direct 30 us. Changed sightings and model removal caused zero further database reads. Save and reload passed.", "remaining": "Online laptop effect unmeasured.", "source": "<storage>/topics/runtime-review-1227/review252.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "handed-over"
branch: "perf/252-sightings-1227@45d2a29efe"
worktree: "mume3d-perf252-1227"
stage_note: "MobDatabase and NotableMobs. After FIX.1942 crowd placement and before PERF.253 roster refresh batching. Passing warm_kinds_smoke logged a dummy renderer null material at warm_kinds_census.gd:240. Landing checks green. Laptop frame-time effect unmeasured."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-perf252-1227", "branch": "perf/252-sightings-1227@45d2a29efe", "started": "2026-12-27T01:31:50Z"}
---

# PERF.252 — Avoid serializing sightings and rebuilding creature entries during room changes
## Goal and scope

The user asked for a review of data structures and repeated runtime work on 2026-12-27.
MobDatabase owns saved sightings and knows when a creature already has a description.

## Acceptance

- Avoid repeated JSON conversion in record_seen and record_update while preserving history and change notifications.
- Preserve the existing description answer for local, imported, aliased and unknown records.
- Verify unchanged and changed sightings and retain copy isolation during background saves.

## Validation

Compare synthetic observations before and after with mobs_smoke. Preserve the file format and every user-facing result.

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

## Independent review 2026-12-27 · 45d2a29efedd · review252

- reviewer: review252
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: 45d2a29efedd
- verdict: land
- check: mobs_smoke, examine_marks_smoke, mob_notes_smoke, keeper_card_smoke
- measured: 200 unchanged sighting comparisons on Arch, JSON 10260 us and direct 30 us. Changed sightings and model removal caused zero further database reads. Save and reload passed.
- remaining: Online laptop effect unmeasured.
- source: <storage>/topics/runtime-review-1227/review252.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
