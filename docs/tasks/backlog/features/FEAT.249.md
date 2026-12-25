---
id: "FEAT.249"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.249 — Named plants and field kinds from the readings' vegetation.flowers and vegetation.crops
## Goal and scope

The user, 2026-11-12 (decision 10): after the roads (FEAT.248), wire named plants, then field kinds, from words already read; no paid reading. The readings hold 1,849 rows in `vegetation.flowers` (drawn today only where also a prop row) and 667 in `vegetation.crops` and `forage.crop`.

Named plants first, as their own looks: thistle on the Road to Tharbad (157 rooms; 120975, 2187), heather on the Old East Road (225; 4470), gorse on the Road to Fornost (85), iris in the Gladden Fields (36; 10067), elanor and niphredil in Lórien (34; 21514, 21502); bramble thicket (370). Then field kinds: furrows (149, Shire), vegetable plot (83, Shire), pipe-weed row (28; 2209 Pipeweed Field, 118166), vine row (29, Rivendell), plus wheat, hay meadow, pasture and orchard rows where the words say.

Models (Model generation owns them, small plant and field pieces): ready or retexture-only fits exist (`rustic_thistle_dry`, `rustic_thorn_bush_dry`, `forest_flowers_white_leafy`; heavy ones like `forest_grass_tall_clump` are too heavy as they are); new: heather, iris, field furrows, vegetable plot, pipe-weed row, vine row. Where a model is missing the rule lands with the plain flower look and records the missing model as a stand-in.

Owned: the closed word lists for flowers and crops, the bake step, the placement of the plant props. Hedge and fence kinds are parked.

## Acceptance

- Rooms whose readings name thistle, heather, gorse, iris, elanor or niphredil show that plant in the ground cover, not generic flowers.
- Then, with the plants in place, rooms whose readings name a crop or field kind show it (furrows, vegetable plot, pipe-weed).
- Words that map to nothing are listed, not guessed.

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule tests: word to plant and field kind, per example room above. Retexture rows are not approved: a retexture of an existing model (10 Meshy credits each) needs the user's yes first; the study's credit estimate is not an order.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 23, decision 10 (then plants, then field kinds).

## Handoff / resume

Updated: 2026-11-12 (filed from the study by the kits-tickets session)
Commit: none
Implemented: nothing; record only
Validation: none yet
Next action: pick up when unblocked; claim with tools/claim.sh
Blockers / unverified: after FEAT.248; the small plant and field models from Model generation

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
