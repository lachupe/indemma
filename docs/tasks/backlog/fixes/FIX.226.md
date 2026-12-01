---
id: "FIX.226"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
legacy_id: "FIX.226"
owner: "unassigned"
stage: "shots"
stage_note: "likely-fixed sweep 2026-11-27 (low): main commit 99a87dfec: FIX.217 done (the user); file FIX.226 (the Great Hall's rock band) and"
---

# FIX.226 — A Great Hall (34276): a stretched, shattered rock band between the wall's cornice and the vault
## Goal and scope

The user, 2026-10-16, in first person in A Great Hall (34276, Moria), looking up past the columns, with a
screenshot (`storage/captures/great-hall-band-20261016.webp`): "What is this texture up there?" Between the wall's
carved cornice and the vaulted ceiling (dark ribs in a grid) runs a band of large triangles with a rock texture
stretched and smeared across them, reading as shattered shards, not as Moria's hewn stone. Find which code draws
that band: the rock above a room's built walls, a room ceiling's rock rib or the instance surround's rock. Make it
read as hewn rock that matches the hall, or not drawn where the vault meets the wall.

## Acceptance

- In 34276 (and the other Moria halls that share it) nothing between the cornice and the vault shows stretched
  triangles; the rock there reads as hewn stone or the vault meets the wall.
- The user's look in first person.

## Validation

A focused check on the band's mesh (UV density or no such piece in a built hall), then tools/quick_gate.sh with
the touched smokes; the user's look.

## Decisions and evidence

Filed by the coordinator from the user's screenshot; the drawing code is not yet identified.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

Capture rooms: 34276
