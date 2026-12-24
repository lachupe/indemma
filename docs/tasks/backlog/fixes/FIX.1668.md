---
id: "FIX.1668"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "overlay_keys_smoke is green on main"}
topic_plan: "self"
fast_check: "overlay_keys_smoke"
deep_check: "landing gate"
review: {"reviewer": "fresh Sonnet reviewer, 24 Dec", "day": "2026-12-24", "sha": "57973f7d966d", "verdict": "land", "check": ["overlay_keys_smoke"], "source": "storage/topics/bugfixing-1223/review-1668.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Sonnet fixer, Bug fix tickets"]
stage: "handed-over"
branch: "fix/1668-overlay-keys-smoke-1224@57973f7d966dd9fbf5f285edac2284ab60b1b205"
worktree: "mume3d-bf-1668"
stage_note: "Review LAND, landing gate passed, no bake."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1668", "branch": "fix/1668-overlay-keys-smoke-1224@57973f7d966dd9fbf5f285edac2284ab60b1b205", "started": "2026-12-24T19:23:48Z"}
---

# FIX.1668 — overlay_keys_smoke is red on main: it reads a made-up map that never went through the bake
## Goal and scope

Request: found by Bugfixing's review of FIX.1666, 2026-12-24; run alone on main 95d38da78b it is red (rented results main-1224-201541-2898292).
Outcome: overlay_keys_smoke is green, and what it holds about room keys and fingerprints is still held.

The guard of FIX.1089 (MapBake.UNBAKED_READ) trips on DiscoveryPolicy.faces -> WayRecords.side_row, asked of the smoke's made-up map.

## Acceptance

- overlay_keys_smoke passes; its made-up maps go through bake_made_up() (tests/baked_fixture), or the check no longer asks a map for way records it has none of.
- tests/unbaked_reads_ratchet.json gets no new row.
- The commit since which it is red is named, with the reason the gate did not select it.

## Validation

- `overlay_keys_smoke`: red on main 95d38da78b, green on the branch (30188 checks).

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

## Note 2026-12-24

Red since 9e37e809f6 (PERF.174, 22 December), which made reading an unbaked made-up map an error. No gate saw it, because the user parked this smoke on 5 November (run by name when overlay keys change). The review suggests taking it into the gate, 24 s; it stays parked by the user's word.

## Independent review 2026-12-24 · 57973f7d966d · fresh Sonnet reviewer, 24 Dec

- reviewer: fresh Sonnet reviewer, 24 Dec
- day: 2026-12-24
- sha: 57973f7d966d
- verdict: land
- check: overlay_keys_smoke
- source: storage/topics/bugfixing-1223/review-1668.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
