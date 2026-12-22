---
id: "FEAT.40"
kind: "feature"
status: "superseded"
priority: "P2"
area: "gameplay/tracking"
legacy_id: "FEAT.40"
owner: "unassigned"
superseded_by: "FEAT.486"
closed: "2026-12-03"
---

# FEAT.40 — Tracks: read the tracks in a room, quick track and pursue
## Goal and scope

The user, 2026-10-15, reviewing their Powwow warrior setup (`/home/db/mume/powwow`, `m` and `pow/`) for Indemma. Their starter aliases are in the Core profile files in the user folder (aliases.txt, vars.txt, bindings.txt, gags.txt).

Powwow's `trt` (track $target) is kept as an alias. Wanted: quick actions to track and pursue, and reading the
tracks in a room ("You see some tracks of X leading north, ...") so they can be shown in the room/3D view. The
parsing belongs in MMapper.

## Acceptance

- Tracks seen in a room are parsed (MMapper) and shown.
- A quick action tracks the target and one pursues along the tracks.

## Validation

To be set by the implementer.

## Decisions and evidence

Not started. Needs design questions to the user before building.

## Decision, 2026-10-15 (the user)

Keep this as a TODO. For now the tracks lines go to the Log: check that MMapper's ranking keeps "You see some tracks
of ..." in the Log and that no default Gag hides it. The `trt` alias (track $target) is in the user's profile.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

## Superseded 2026-12-03 by FEAT.486

FEAT.486 (hunting: track and pursue, P1, the user 2026-12-03: "track!") carries this ask with the study of MUME's lines and the map, 3D and HUD design.
