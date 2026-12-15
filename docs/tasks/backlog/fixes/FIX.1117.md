---
id: "FIX.1117"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix1117-reed-main"
---

# FIX.1117 — A plant drawn as a few flat green triangles beside the body at A Worn Path (253)
## Goal and scope

Reed beds scale a small flat kit plant to chest height. Use the installed reed clump for the reed role
through `model.replacement` in `ModelSet.entry`. `NatureKit.entry_of` consumes the resolved model.

## Acceptance

- The reed role resolves to a drawable model in the release pack at a suitable native height.
- Check the whole room at A Worn Path (253) after the tile bake, including the plants beside the body.

## Validation

`tests/reed_beds_smoke.gd` checks the resolved release path, mesh surfaces and scale at the bed height.
Inspect the whole room against the original request picture.

## Decisions and evidence

The original plant was 0.28 m tall. The installed rush clump is 1.2 m tall for a nominal 1.6 m bed.
The runtime check replaces the source-text parser from the original handover.

## Handoff / resume

2026-12-15. Integrated `dfc674dc8d` from board message `71f5a8`. The current integration needs its
gate, a compatible tile bake and whole-room verification.

## Request (the user's install, 2026-12-12)

| request | room | words | picture |
|---|---|---|---|
| 83d256a5fb6bb0a9f86ddc90f87e4d8f | 253 A Worn Path | "what is this 3 polygons goodness behind my char?" | `<keep>/finds/request-pictures/83d256a5fb6bb0a9f86ddc90f87e4d8f.webp` |

Arrived 2026-12-12T10:30:12Z, install 10947ad3, client 0.2.0. Picture: on sandy ground by the water, a plant (bush or reed clump) drawn as a few large flat dark-green triangles, about the body's height; small triangle clusters of the same kind to the right.
