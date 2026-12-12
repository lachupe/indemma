---
id: "PERF.100"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.100 — Entering the Dwarven Halls: one 7.5 s frame, room.build 4955 ms for 34 rooms built at once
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

## Seen 2026-12-12 (the user, playing on the edit machine's Windows, RTX 5060 Ti; logs in `<storage>/perf/windows-1212/`)

    Building The Dwarven Halls of the Blue Mountains: 34 rooms, over the next frames...
    Long frame 2325: 7520 ms (work 7508 ms): room.build 4955 ms, other 1527 ms, body_room 500 ms, land 252 ms, step.panel 101 ms, readback.source 32 ms; nodes +88, memory +0 MB

"over the next frames" is what the client says, yet one frame took the whole build: room.build ran without the fill's
time slice. Split off PERF.99 (long frames on a play walk) at the coordinator's word, 2026-12-12.
