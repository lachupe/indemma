---
id: "FIX.1116"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1116 — Footsteps not heard on the Road to the Grey Havens (1871) with the footstep sounds switched on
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

## Request (the user's install, 2026-12-12)

| request | room | words | picture |
|---|---|---|---|
| 061f472cdccc511f968a86ad178d8c19 | 1871 Road to the Grey Havens | "cant hear footsteps" | `<keep>/finds/request-pictures/061f472cdccc511f968a86ad178d8c19.webp` |

Arrived 2026-12-12T10:41:25Z, install 10947ad3, client 0.2.0. The user, 2026-12-12: the complaint came with a screenshot of the settings showing the footstep sounds configured on. Footsteps are FEAT.550's (action sounds: footsteps by ground).
