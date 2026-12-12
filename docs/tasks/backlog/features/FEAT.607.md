---
id: "FEAT.607"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.607 — Bake areas without the Pandora map: step 1m becomes area masks from pandora_areas.json on MMapper's graph alone
## Goal and scope

The user, 2026-12-13: "Why is anyone still using pandora results? All it should have been - layout, imported as some hints converted in a sort of hand layer, which is overridden by real hand layout."

The seed part is already so: data/overlays/pandora_seed.json is the hint layer under the readings and the hand (MapOverlay.DEFAULTS), and Pandora gives no height fact (bake/land/knowledge.py, the user 2026-11-01). What is left: step 1m (bake/inputs/pandora_match.py) still matches every bake's map against the 2015 Pandora file to decide which MMapper rooms belong to each area of data/world/pandora_areas.json, and 1t, 1r, 5 and 7 read that mask. The areas' own definitions (anchors, ways in, traversal, hand lists) are on MMapper's graph already. Wanted: the area masks from pandora_areas.json on MMapper's graph alone, no Pandora file in the bake, the step renamed for what it makes; the map reader and the key rule that 9 other modules import from pandora_match.py move to their own module. Part of FEAT.586.


## Acceptance

- No bake step reads the Pandora map; every non-draft area's rooms the same as today's match mask (or each difference listed and accepted).

## Validation

The mask compared room by room with data/world/pandora_match.json of the 2026-12-12 bake; the batch's release bake.

## Decisions and evidence

ADR 0020 (the Pandora layer is applied and done; later hand moves win).

## Handoff / resume

Updated: 2026-12-13
Commit: none
Implemented: nothing yet
Validation: none
Next action: in the conversion batch
Blockers / unverified: none
