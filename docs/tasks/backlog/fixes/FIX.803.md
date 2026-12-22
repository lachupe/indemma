---
id: "FIX.803"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.803 — A room's masonry has one owner: MasonryRule.of(); proven caves dressed as caves, no share limit
## Goal and scope

The user, 2026-12-02 (via the coordinator): "There should be no such strange limits. If the rooms are read and peoven to be
caves - dress them as caves, though in BM likely hewn, very straight lines, rough but flat floor and rough ceiling. Manual
overrides may correct that". Decision: ADR 0218 (refines 0104).

The fact "a room's masonry" had no owner: MapOverlay.resolve() set it four times in a row (the readings' materials, MaterialRule.lay_uncut,
ComplexRule.lay, the hewn step) and tests/readings_places_smoke.gd recomputed it a fifth time. Two map-tier reds on main came of it
(FIX.746): readings_places (Escape Route 18094, 17658: a place reading's `hewn` overwritten by the complex's worked masonry) and
dressing_ratchet (the Blue Mountains' share 0.1304 over a 0.105 ceiling, 12 of its 15 natural rooms stated natural by hand).

Fact and owner: `room.masonry`, owner tools/found_gd/rooms/masonry_rule.gd:of (new row in docs/contracts/facts.json).

## Acceptance

- One owner: MasonryRule.of() answers {masonry, hewn, cut_kit, stated}; resolve() writes the answer once; ComplexRule.lay and
  MaterialRule no longer write masonry (lay_uncut deleted); the registry forbids `["masonry"] =` / `["hewn"] =` elsewhere.
- A proven cave of a complex is dressed as a cave; in a stone-cutting complex (the Blue Mountains) as cut rock (hewn); a hand's
  `masonry: natural` keeps it natural; a stated `hewn` keeps a complex room cut rock.
- tests/dressing_ratchet.json deleted; tests/dressing_rule_smoke.gd holds every room to its verdict, no share limit.
- readings_places asks the owner (MasonryRule.of_words()).

## Validation

tests/masonry_rule_smoke.gd (fast, 10 checks); map smokes dressing_rule, readings_places, room_materials green on the branch;
quick_gate. Pictures: the Blue Mountains' caves that turn hewn (a trial look, the coordinator's call).

## Decisions and evidence

- ADR 0218. Census of main (storage maptier-1202/census.json): 115 walled rooms, complex 100, natural 15 (12 stated by hand);
  after (census-after.json) the same verdicts; the 3 natural rooms not stated by hand (18093 and 18095 Escape Route, one with
  living-rock walls) now hewn, and 18094, 17658 cut rock as their place reading says: about 5 rooms change look.
- Share and count ratchets in general: FIX.804.

## Handoff / resume

Updated: 2026-12-02 (CET)
Commit: fix/masonry-owner
Implemented: MasonryRule.of(), resolve() wired, writers removed, ratchet replaced by rule, registry row, ADR 0218
Validation: see above
Next action: trial look at the Blue Mountains caves after landing
Blockers / unverified: pictures

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (e3406546d8 2026-12-02 FIX.803: a room's masonry has one owner, MasonryRule.of(); proven cave); not re-verified by picture.
