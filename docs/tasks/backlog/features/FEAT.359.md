---
id: "FEAT.359"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.359 — New-map intake: one checklist and an idempotent rekey
## Goal and scope

Taking in a new map (nazgum+Faine, package s1125s, 2026-11-25) meant finding the map-bound files by hand, and tools/map_rekey.py rewrote 22 files twice on a merge. Owned: docs/manual/new-map-intake.md, tools/map_rekey.py, tests/test_map_rekey.py. The automatic part is tools/preflight.py map-bound (FEAT.357).

## Acceptance

- One manual page lists every map-bound file with the command that remakes or checks it, linked from docs/manual/README.md.
- A second map_rekey run with the same export writes 0 files (record data/world/rekey_state.json; --again forces).

## Validation

python3 -m unittest tests.test_map_rekey (RekeyTwiceTest); tools/quick_gate.sh.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
