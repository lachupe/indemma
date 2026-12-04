---
id: "FIX.851"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.851 — Model lines drawn nowhere: 5 census rooms and 7 hand places (entrance_models_smoke drawn check, FIX.797 H1)
## Goal and scope

The first drawn check of the model lines (tests/entrance_models_smoke.gd drawn_checks(), FIX.797 H1) finds 12 lines whose model stands nowhere: 5 census room lines whose building MapRoof stands no model over (build_turf_model() adds nothing: mume:13532070 An Old Decaying Farmhouse House_Ruined, mume:14112993 Watchtower Tower_Small_Mannish, mume:14160215 Inside the Belly of an Old Tree Single_Tree_Hollow_Old, mume:1999421 Fortress Numenorean_Tower_Ruined_Shell, mume:591037 Decaying Building Ruined_Stone_Cottage) and 7 hand place lines whose world front draws no node with their file (space:dunlending-hut and space:inside-a-dobac-hold Dunland_Round_House, space:entrance-to-a-tunnel Rock_Entrance_Free_Dark, space:in-a-small-encampment Dunland_Palisade_Gate, space:savage-garden Castle_Ruined_Broken_Road, space:the-dwarven-halls-of-the-blue-mountains Blue_Mountains_Hold (drawn as a cave mouth with a frame), space:the-old-castle Overgrown_Watchtower; dunlending-hut and the-old-castle build no icon at all). The same before and after the census move.

Fact and owner: hand.model, building.census_model (drawn_check tests/entrance_models_smoke.gd)

## Acceptance

- Each line's model stands drawn (or the line goes, by the hand for the hand's); tests/drawn_models_ratchet.json falls to 0.

## Validation

entrance_models_smoke on the real map; look views of the 12.

## Decisions and evidence

Evidence: <storage>/houses-sides-1202/h1/drawn-nowhere.txt. ADR 0216: a hand model the rule cannot seat is moved and reported, never dropped.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none (filed from fix/chooser-types, FIX.797 H1)
Implemented: nothing yet
Validation: none yet
Next action: read why build_turf_model() refuses the 5 and why the 7 fronts build no model node
Blockers / unverified: none
