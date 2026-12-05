---
id: "FEAT.508"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.508 — Pool membership is a field of the made-for binding: a model's file name no longer decides which archetype pool draws it
## Goal and scope

The user, 2026-12-05, on the 12 made-for questions (rename question: "option 1 (pool membership as data, then plain mob names) ... and with the next MAJOR base?"): "decisions - all as recommended".

Today CreatureCatalogue (src/runtime/data/creature_catalogue.gd) pools a model by the words of its file name
(tokens_of()), so 48 models made for a mob also serve an archetype pool through a word in their name (lupus, ork, fly,
uruk, hulk...), and data/creature_catalogue.json carries model words that exist only for our own bodies. Make pool
membership data: a made-for binding may say `"pool": "ARCHETYPE"` (data/mobs/made_for.json, owner MadeFor,
src/runtime/data/made_for.gd); the catalogue adds bound models to that pool only, and a bound model with no pool joins
none, whatever its name. Migrate the 48 (list: storage asset-audit/rename-plan.md, "Pools change with names") so every
unbound mob draws what it draws today, then drop the catalogue's own-body model words.

Fact and owner: new: creature.pool-membership, owner MadeFor (made_for.gd) over made_for.json; CreatureCatalogue reads it.
Related: FEAT.507 (made-for table, ADR 0254); FEAT.509 (the rename, after this).

## Acceptance

- A bound model joins an archetype's pool only through its binding's `pool`; renaming its file changes no pool.
- Unbound mobs draw the same pools as before the migration (a census of picks before and after, by key).
- tools/made_for.py check fails on a `pool` naming no archetype; tools/images/tripo_install.py body writes `pool` for --pool.

## Validation

tests/test_made_for.py (the rule), creatures_smoke.gd and made_for_smoke.gd through quick_gate.

## Decisions and evidence

- The user, 2026-12-05, on the 12 made-for questions (rename question: "option 1 (pool membership as data, then plain mob names) ... and with the next MAJOR base?"): "decisions - all as recommended".
- Plan and the 48 models: storage asset-audit/rename-plan.md (option 1); audit: storage asset-audit/made-for-history.md.

## Handoff / resume

Updated: 2026-12-05 (CET)
Commit: none
Implemented: none
Validation: none
Next action: design review of the catalogue change, then the migration on one branch
Blockers / unverified: none
