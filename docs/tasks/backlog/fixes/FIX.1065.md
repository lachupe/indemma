---
id: "FIX.1065"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1065 — Warrior's Relaxation Room: broken ground on the far land and building storeys too high at miniature scale
## Goal and scope

The user, 2026-12-10, from their install 86c4c606 (request e8736060f6aa631f7d540842ec1fe8ec, Warrior's Relaxation Room 102589), verbatim:
"broken grounds, walls and storeys of the building are too high for the miniature versions"

Two faults in one look over the town at night: (1) the far land beyond the town is drawn as dark jagged spikes against the sky ("broken grounds"); (2) the town's miniature buildings get walls and storeys at full height, too high for their miniature scale. Related: FIX.370 (miniature side pieces at the wrong size), FIX.998 (broken terrain under models).

Picture: `<keep>/finds/request-pictures/e8736060f6aa631f7d540842ec1fe8ec.webp`

Fact and owner: not looked up (`tools/facts.py who storey`, `who far`)

## Acceptance

- The far land seen from the town has no spikes against the sky.
- A miniature building's walls and storeys scale with the miniature.

## Validation

quick_gate; a picture of the room's view.

## Decisions and evidence

- 2026-12-11, Bug Fixes session: filed from the user's request (intake).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
