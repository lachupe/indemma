---
id: "FIX.1099"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1099 — Land cuts over the shader's 16: 32 cuts on a play walk, nearest dropped 3 km away (FIX.879 back)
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

## Seen 2026-12-12 (the user, playing main ca67ec5aba)

    WARNING: WorldTerrain: 32 land cuts, the shader holds 16: the 16 farthest (nearest dropped 3039 m from the focus) drawn uncut
    at cuts_for_shader (world_terrain.gd:542) <- push_cuts <- set_cuts <- show_owned <- update_mask_now <- update_mask <- prepare_mask <- process_frame_work

FIX.879 (done) covered this limit; the count now passes it again.
