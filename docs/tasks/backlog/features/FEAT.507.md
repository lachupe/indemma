---
id: "FEAT.507"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.507 — Asset usage audit: which models ship but are unused, where an old model is used though a newer generated one exists, and what can be thrown out
## Goal and scope

The user, 2026-12-04, during the v0.0.1 licence check (town/hi3d shipped though unused; the Tennessippi treant still
drawn for Old Man Willow and the ents though new generated models exist): "town hi3d - yes! should not be shipped. I
am not sure why asset worker did not mark it as not used. This raises the question, together with the willow and
teant question - how man new models are NOT used, and how many old ones are used instead. And how many we could just
throw out."

Answer with a table, per asset folder and per model: in the release set (data/release/<pack>.txt / tools/assets.py
release), referenced by the game (data: mobs, things, zone_models, catalogues, kits; code), drawn in a tour or capture,
size; and for each mob/thing/kind: the model used now vs newer generated models for it (Meshy/Tripo folders,
model-process catalogues). Then three lists for the user to decide: (a) unused, can go from the release set (and the
store), (b) old used where a newer one exists (switch), (c) newer not used (wire or drop).

Fact and owner: "what ships": the release set (tools/store_check.py release_set_files over data/release/*.txt);
"which model a mob uses": data/mobs/zone_models.json, data/things/mob/*.json (tools/facts.py who). Why the release set
kept an unused folder (town/hi3d) is part of the answer: fix the rule at its source so an unused folder cannot ship.

## Acceptance

- The table and the three lists in <storage>/asset-audit/ and summarised here; the user decides per list.
- A check that a release-set file no game data or code references fails (or warns) the release build.

## Handoff / resume

Updated: 2026-12-04 CET
