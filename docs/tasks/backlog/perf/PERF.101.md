---
id: "PERF.101"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.101 — 0.2.0 one-off long frames: first step's step.land 685 ms and view.minimap 175 ms, room.props 312 ms, kit.load 284 ms
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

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

## Seen 2026-12-12 (the user's release 0.2.0 run on the edit machine's Windows, RTX 5060 Ti; `<storage>/perf/windows-1212/extracted/logs/godot.log`)

    Long frame 1083: 1435 ms (work 1432 ms): step.land 685 ms, view.minimap 175 ms, terrain.rings 109 ms, step.panel 104 ms, kit.load 73 ms, body_room 64 ms
    Long frame 1113: 336 ms (work 327 ms): room.props 312 ms, draw 9 ms, explorer 3 ms
    Long frame 1913: 355 ms (work 352 ms): kit.load 284 ms, room.props 47 ms, room.sides 6 ms

Frame 1083 is the first step after loading. Split off PERF.100 at the coordinator's word, 2026-12-12; not worked yet.

## Refresh 2026-12-22

The frames of release 0.2.0, one by one: view.minimap is PERF.144 (done, 82303cc70a); kit.load is PERF.127 (all models loaded at start, landed); step.land is in part PERF.154 (ground mask later, landed 1ee489c18f); room.props is covered in part by `prepare_props`. Next: look for the four names in a log of a current build and close what is gone.
