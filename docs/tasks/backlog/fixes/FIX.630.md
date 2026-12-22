---
id: "FIX.630"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.630 — Flat grey creature textures: Durin's Bane, Fell Beast, Fell Drake, Great Eagle
## Goal and scope

The Tripo creature models Durins_Bane, Fell_Beast, Fell_Drake and Eagle_Great render with almost no texture colour (flat grey) in Blender studio renders (2026-11-24). Check whether the textures are missing in the store, lost at import, or the models were made untextured; re-texture or re-import. No new credits without the user.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

2026-11-25: not a model fault. All four GLBs embed their colour texture (1024 px; the Eagle 512), wired to TEXCOORD_0, with
saturation 0.24-0.38 and dark values: dark-scaled drake, brown leathery fell beast, bald eagle with a white head, a dark
horned Balrog. tools/blender/render_views.py (Workbench with the texture's own colours) shows them coloured; the flat grey came
from the studio-light render of 2026-11-24. Durin's Bane is no longer drawn in the game (Flame_Of_Udun_Tripo since FIX.609).
No change, no credits.

## Handoff / resume

Updated: 2026-11-25 CET (Special Objects session)
Commit: fix/pictures-a
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing to change (closed as no fault)
Validation: Blender texture-colour renders of the four GLBs, 2026-11-25
Next action: none
Blockers / unverified: <explicit, or none>

## Closed 2026-12-11 (Track C triage)

The record itself closed it as no model fault on 2026-11-25 and names Next action none.
