---
id: "FIX.1119"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1119 — Grass cover drawn in square blocks over the fields at Far Downs (2043), new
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
| fe1fb12acd407c53afd20a5e0947c15b | 2043 Far Downs | "strange square pattern. this is new" | `<keep>/finds/request-pictures/fe1fb12acd407c53afd20a5e0947c15b.webp` |

Arrived 2026-12-12T10:38:04Z, install 10947ad3, client 0.2.0. Picture: high view over grassland; the tall grass cover stands in square and rectangular patches with straight edges and bare ground between them, a grid over the whole field.

## The user, 2026-12-12 (after the triage)

"I didnt notice the grid, i guess. I'd like it to change": the grid may not be new; it is to go either way. Analysis so far: the baked
ground field's tall_grass weight round 2043 is smooth (decoded ground_field.bin), and CoverPlan.plan_grass_cell scatters over the whole
cell box, so neither makes the gaps; next a full-map probe tagging the grass instances at 2043 by source (room dressing scatter in
RoomArea.dressing_of, the player-area rule 7ec46680da, PERF.36 dressing rows 95ff6270e8).

