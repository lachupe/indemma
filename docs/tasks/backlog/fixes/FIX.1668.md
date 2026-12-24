---
id: "FIX.1668"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "overlay_keys_smoke is green on main"}
topic_plan: "self"
fast_check: "overlay_keys_smoke"
deep_check: "landing gate"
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
