---
id: "FIX.2555"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2555 — Other glowing and hazy surfaces may be too dark on web and mobile, as the mirror was
## Goal and scope

Outcome: every surface that gives its own light is as bright on the Compatibility renderer as on Forward+.
Fact and owner: src/shared/world/shaders/colour_space.gdshaderinc (light_out, to_output)

## Found 2027-01-02, while fixing FIX.2532

FIX.2532's mirror was too dark because light in linear values went into EMISSION, which the Compatibility renderer decodes once more. These lines write EMISSION without light_out() or to_output(). Read in the code only, not compared in pictures; each depends on whether its colour is linear there:
far_canopy.gdshader:52, far_tree_pictures.gdshader:49, far_river.gdshader:16, window_glow.gdshader:67, lamp_glow.gdshader:27, house_relief.gdshaderinc:414 and 426, palette_canopy_body.gdshaderinc:92, and the glow factor of inlay_lines.gdshader:18, which is multiplied after the conversion.

## Acceptance

- Each listed line is either shown equal on both renderers or corrected with light_out().
- A rule test keeps any new EMISSION line from skipping the conversion.

## Validation

tests/test_shader_colour_space.py; one view each of far forest, a lit window and a lamp at night on both renderers.
