---
id: "FEAT.444"
kind: "feature"
status: "superseded"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.673"
closed: "2026-12-21"
---

# FEAT.444 — Automatic player scaling in crowded places
## Goal and scope

Players are scaled down automatically where a place gets too crowded (cities, Moria). ADR 0089 stands meanwhile: bigger rooms first, a scaled play zone only as fallback; this ticket is that automatic scaling, which does not exist yet.

## Acceptance

- A crowded place scales the players drawn in it by itself, with no hand setting.
- Open: the crowding threshold and the scale curve (the user decides taste; `## Question for the user`).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

The user, 2026-12-01: "scaling of players should be applied when it gets too crowded. Automatically. We dont have it yet". Relates to ADR 0089 (bigger rooms first) and the September idea of scaled local spaces.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Answer 2026-12-08

The question: How crowded must a place get before players are drawn smaller (how many in a room or place), and how small may they get?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> haven't seen it yet

## Superseded 2026-12-21 by FEAT.673

FEAT.673 shrinks figures in crowds automatically. Audit 2026-12-21, reviewed by Fable.
