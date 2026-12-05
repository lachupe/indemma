# 0254 — A model made for a mob is bound to it exactly; nothing unused ships
Status: accepted
Date: 2026-12-04   Decided by: the user
Tags: models, assets, release, store   Tickets: FEAT.507

## The user's words
> When we drop a model, i often say - this is the model for a "demon wolf". This means, I 100% want this model to be used for all demon wolves. If it is not, a warning must happen. There must be a line somewhere demon wolf -> exactly this model. Only if file load fails (warning) it may be replaced by some generic. The game should not try to look for some matches, if we made a model specially for it. And we made like 100 models for specific mobs and mob groups

> However, do not delete the models fully, lay them back in the pool of our assets. We may go into new zones and get listing of like 200 new mobs soon. Just do not push the models into the release

(the user, 2026-12-04, during the v0.0.1 licence check: the new Tripo Old Man Willow sat unused beside the old treant, and the unused town/hi3d models shipped.)

## Context
Nothing linked a newer model to the thing an older one drew: a mob's body came from a hand entry in data/mobs/mobs.json,
else a notable in data/mobs/notables.json, else the creature catalogue's name match, each holding its own model path.
The seed (FEAT.507) found the same mob given different models in two of them (a pin over a notable, a room line's pin
over a notable's name, a notable whose names other notables won), so a made-for model could sit unused unseen. The asset
census only noted the 1,321 released files nothing reached.

## Decision
1. **One table, one owner.** data/mobs/made_for.json binds a mob (data/mobs/mobs.json key, line: keys included) or a
   notable (data/mobs/notables.json key) to exactly one model, with the date, pack and, where recorded, the user's words.
   A key is in one binding at most. Neither mobs.json nor notables.json names a model for a bound key; their entries keep
   only the look (archetype, height, tint, clips, accessories). `waiting` lists made-for models no line binds yet, for
   the user.
2. **The game asks it first.** src/runtime/data/made_for.gd (MadeFor): MobDatabase.assignment() and NotableMobs.look_of()
   lay the bound model over the look before any hand model, notable model, name match, archetype pool or zone model. A
   bound model whose file is missing gives the generic body (the unbound path's) and one named warning; a hand choice
   naming another model for a bound mob is overridden with one warning.
3. **The writer.** tools/images/tripo_install.py pin and tools/made_for.py bind write the line when a model is installed
   for a mob ("this is the model for X" goes in `said`).
4. **The check** (tools/made_for.py check, tests/test_made_for.py in the gate; tests/made_for_smoke.gd): every bound model
   is in the release set and is what RoomOccupants draws for each bound mob and notable; a key bound twice, a second
   writer, a shadow (a hand entry, a bound room line or another notable winning a bound mob's name) fails; a model of a
   pack the user made per mob that neither a binding nor `waiting` holds fails.
5. **Nothing unused ships.** tools/asset_census.py check fails on a released file nothing reaches unless its release-list
   line carries `# reserved: PURPOSE`. Out of the release means the release lists only: the file stays in the store and
   keep/ (the pool, tools/assets.py find), never deleted.
6. **A model is named after what it was made for** (the user, 2026-12-05: "rename the files to the target mobs name").
   tools/images/tripo_install.py body takes the mobs or notables (`--mob`, `--notable`), names the file after the first
   (tools/made_for.py model_name: Swarm_Of_Blow_Flies_Tripo.glb; a pool word fused with the word before it, Greywolf, so
   the name pools nothing) and binds it at once; a binding's `record` cites the history that names its mobs, `said`
   keeps the user's own words. The installed models are renamed the same way, after pool membership becomes a field of
   the binding (the user, 2026-12-05: "decisions - all as recommended"; FEAT.508, then FEAT.509).

## Why
The user's: a model made for a mob must be drawn for it, and an unused model must not ship.

## Consequences
- Refines 0196 (the release set): an unreached released file is now a failure, not a note; and 0152 (an unplaced model
  is reported, not blocking) for the release set: unplaced is fine in the pool, not in the release unless reserved.
- The 1,321 files the census found unreached on 2026-12-04 carry `# reserved: FEAT.507 list a/c ...` until the user
  decides each list (<storage>/asset-audit/); a decided line leaves the release (tools/assets.py retire) or keeps a real
  purpose.
- A file on a checkout's disk that no store pack version holds is a leftover of an older pull: a census note, never a
  release failure (the meshy-rustic *_Image_1.jpg reds).
- Readers that mirrored the choice read the table too (tools/model_coverage.gd).

## Sources
FEAT.507; data/mobs/made_for.json; src/runtime/data/made_for.gd; tools/made_for.py; tools/asset_census.py; the
coordinator's relay of the asset reshaping session, 2026-12-04.
