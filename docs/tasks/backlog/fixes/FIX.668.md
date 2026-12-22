---
id: "FIX.668"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.668 — House socket pad is a green square plate instead of the land flattened: the pad must be the area's own surface (grass, city ground...) levelled, sized to the model
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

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

## Request and captured context

The user, 2026-11-26 (main 693bc55e8, after batch H houses steps 5/7/8): "the special object solution of flat socket does not quite work. The models are very often smaller then the socket, so this green usually square thing replaces terrain underneeth the room. The idea was that the terrain is changed, there is a flat surface, but the surface is actually the same as it otherwise would be in this area - may be grass, may be city terrain, may be something else."

## Rule (the user's intent)

- A house socket is a change of the land's HEIGHT only: the terrain under and just round the model is levelled to one flat height.
- Its SURFACE stays what the land there would be: the same ground material and blending as the surrounding area (grass, city ground, road, sand, snow...). No separate plate mesh, no fixed green, no square edge.
- The flat area follows the model's drawn footprint (after its fit scale, cf. side_small.model_reach() / drawn_footprint()) plus a small margin, eased into the slope round it, not the whole room/cell square.
- Applies to every open-world house model on a socket (FEAT.271 step 3).

## Acceptance

Pictures of several socketed houses on different grounds (field, town street, hillside): no square green plate visible; the ground under and beside the house is the area's own surface; the house stands level with no gap or buried base.

Links: FEAT.271 (houses, flat sockets), MAPEDIT.1239 (11214 house on broken terrain), FEAT.297.

### Second case (the user, 2026-11-26)

"this green platform sometimes lands on a hill and the hill is then sometimes SMALLER then the green platform. so it hangs in the air, tears the terrain and in general misbehaves"

- On a small hill or knoll the square plate is wider than the hilltop: its edges hang in the air over the slopes and the terrain round it tears (gaps, stretched faces).
- Acceptance adds: a house on a small hilltop stands on levelled ground no wider than the hill can carry (or the hilltop is widened just enough, eased, per the modest-land rule); no part of the socket floats, no torn terrain at its edge. Pictures of at least one such hilltop house.

Example (the user): west of 692.

Capture rooms: 692

## Acceptance 2026-11-28: broken

The user's words (tools/accept.py, 2026-11-28-1321.json):

> Room 9904, haus north sits on a green platform. May be because its a miniature it is still broken

Pipeline 2026-12-01 (ticket cleanup): branch fix/houses-a3 gone (2026-12-01); back to the open pool.

Note 2026-12-10 (fix/terrain-under-models, FIX.998): under a house model whose rooms are plates (a miniature with a cellar, not
on the land), the land is now drawn while the body is outside (it was cut and nothing drew); the pad rule here (house_floor) is
unchanged.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: FIX.998 (6710458814, f85a9f1163) draws land under house models; pad rule unchanged; green plate not rechecked
