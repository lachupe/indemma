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

### The user's rule, 2026-12-04 (verbatim): "made for" binds exactly

"Nothing links a newer model to the thing an older one draws. That's how the new Tripo Old Man Willow sat unused next
to the old treant. This needs to be changed. When we drop a model, i often say - this is the model for a "demon wolf".
This means, I 100% want this model to be used for all demon wolves. If it is not, a warning must happen. There must be a
line somewhere demon wolf -> exactly this model. Only if file load fails (warning) it may be replaced by some generic.
The game should not try to look for some matches, if we made a model specially for it. And we made like 100 models for
specific mobs and mob groups"

So, one owner (an ADR in the same landing):
- One table binds a mob, or a mob group, to exactly one model made for it (e.g. "demon wolf" -> its file); the user's
  "this is the model for X" when a model is dropped becomes a line there, with the date and the words.
- The game uses the bound model for every such mob, before any matching (name heuristics, archetypes, zone models,
  generic kinds); matching runs only for a mob with no binding.
- A bound file that fails to load is replaced by the generic, with a warning (once, named).
- A check (gate, and a warn line in play): every bound model is in the release set and drawn for its mob; a model
  marked "made for" anything that no binding uses, or a mob whose binding is shadowed by another rule, fails or warns.
- Seed: the ~100 models the user made for specific mobs and groups (find them: the model catalogues, data/things, the
  intake records and the store's provenance "made for"/requests), each bound or listed for the user to confirm.

The user, 2026-12-04, on what to do with the unused ones: "However, do not delete the models fully, lay them back in
the pool of our assets. We may go into new zones and get listing of like 200 new mobs soon. Just do not push the models
into the release". So nothing is deleted from the store or keep/: an unused model leaves the release set only (it goes
back to the asset pool, findable with tools/assets.py find for new zones' mobs); "can go" in the lists means "out of
the release", never "delete".


### Follow-ups (2026-12-05)

The user, 2026-12-05: "decisions - all as recommended" (the 12 questions of storage asset-audit/made-for-history.md).
Pool membership as a binding field: FEAT.508. The library rename after it: FEAT.509.

## Acceptance

- The "made for" table exists with one owner; every model made for a mob is bound; a bound mob is never drawn with
  another model but on a failed load (warning); the check above runs in the gate.

- The table and the three lists in <storage>/asset-audit/ and summarised here; the user decides per list.
- A check that a release-set file no game data or code references fails (or warns) the release build.

## Handoff / resume

Updated: 2026-12-04 CET

Slice 1 (feat/made-for-507, on release/test-1204): the made-for table data/mobs/made_for.json (ADR 0254, facts row
figure.model; MadeFor in MobDatabase.assignment() and NotableMobs.look_of(), first), 146 models bound to 428 mobs and 66
notables, 5 waiting; tools/made_for.py check (tests/test_made_for.py in the gate) and tests/made_for_smoke.gd (each bound
figure through RoomOccupants); tripo_install.py pin writes the binding. asset_census.py check fails on an unreached released
file without `# reserved:`; leftovers no store version holds are a note (the meshy-rustic reds). The lists for the user in
<storage>/asset-audit/ (a 210 models / 1,141 files / 149 MB, b switched + open, c 88 models / 180 files / 140 MB,
UNCLEAR); their release lines reserved "FEAT.507 list a|c" until decided. Next: the user's decisions per list (retire the
decided lines with tools/assets.py retire; bind or drop the waiting five).
