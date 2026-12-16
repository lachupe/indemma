---
id: "FIX.1117"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "82cc6cddaaea 2026-12-15"
asked_user: "2026-12-16 82cc6cddaaea 1ff70c94d0421d68 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix1117-reed-main"
---

# FIX.1117 — A plant drawn as a few flat green triangles beside the body at A Worn Path (253)
## Goal and scope

Reed beds scale a small flat kit plant to chest height. Use the installed reed clump for the reed role
through `model.replacement` in `data/props/rules.json`. `ModelSet.entry` reads both model tables for
`NatureKit.entry_of` in the room tile producer and the game.

## Acceptance

- The reed role resolves to a drawable model in the release pack at a suitable native height.
- Check the whole room at A Worn Path (253) after the tile bake, including the plants beside the body.

## Validation

`tests/reed_beds_smoke.gd` checks the resolved release path, mesh surfaces and scale at the bed height.
`tests/graphics_settings_smoke.gd` compares full and light paths. `tests/test_bake_runtime_separate.py`
checks that shared code introduces no new decision. Inspect the whole room against the original request picture.

## Decisions and evidence

The original plant was 0.28 m tall. The installed rush clump is 1.2 m tall for a nominal 1.6 m bed.
The runtime check replaces the source-text parser from the original handover.

The shared decision check rejected the GDScript tables as the owner. The existing prop rules input
now holds both mappings. The bake and game still use the same reader and imported piece catalogue.

## Handoff / resume

2026-12-15. Integrated `dfc674dc8d` from board message `71f5a8`. Board review `0b8cc3228536` confirmed
the migration of all 11 replacements and 40 light variants. Jobs `proof-model-rules-2fc38aacd104`
and `proof-model-drawn-2fc38aacd104` passed three Python modules and three uncached Godot tests,
including 13 reed checks and 579 graphics checks. The combined gate on `af14ffb888` then caught three
static fields in the reader. `ModelSet.entry` now reads the preloaded rules locally without a second
cache. Verify the corrected gate, compatible tile bake and whole room.

## Request (the user's install, 2026-12-12)

| request | room | words | picture |
|---|---|---|---|
| 83d256a5fb6bb0a9f86ddc90f87e4d8f | 253 A Worn Path | "what is this 3 polygons goodness behind my char?" | `<keep>/finds/request-pictures/83d256a5fb6bb0a9f86ddc90f87e4d8f.webp` |

Arrived 2026-12-12T10:30:12Z, install 10947ad3, client 0.2.0. Picture: on sandy ground by the water, a plant (bush or reed clump) drawn as a few large flat dark-green triangles, about the body's height; small triangle clusters of the same kind to the right.
