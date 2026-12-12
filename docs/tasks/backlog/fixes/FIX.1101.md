---
id: "FIX.1101"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1101 — Instance rooms' natural floors hidden by their frames after pkg29 (794, 5616, ...)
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

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: Every instance room has its floor terrain; no natural floor is hidden by its frame: ["794 Small Earthchamber (natural floor MOUNTAINS hidden by its frame)", "5616 The Hidden Passage (natural floor MOUNTAINS hidden by its frame)", "5621 Dark Hallway (natural floor MOUNTAINS hidden by its frame)", "12348 Dwarven Tunnel (natural floor MOUNTAINS hidden by its frame)", "12349 Dwarven T

Log: <storage>/tmp/indemma-gate-2266057/main-map/instance_floors_smoke.log. pkg29's landing gate did not run this test.
