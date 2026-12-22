---
id: "FEAT.283"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-15"
---

# FEAT.283 — Corpse words choose the body, skeleton or carcass model; the bone cave of the Lhun Valley by hand
## Goal and scope

The user, 2026-11-15 ("Yes, please"): the three corpse models of FEAT.270's kit (a lying body, a lying skeleton, an animal carcass) are
used by the words, not only by a hand. Where a room's words say a corpse, body or bodies lie there for good the prop is `corpse:body`;
a skeleton or the remains of a person `corpse:skeleton`; a carcass, carrion or a dead animal `corpse:carcass` (new appearance, piece
`carcass_animal`). One owner: `corpse_look()` in tools/props_bake.py, called from `y13_look()`, as the other kinds' looks are; words that
fit several take one by a hash of the room key. Never a slain mob's corpse, never gore. The skeleton of an animal alone stays the `bones`
kind (no animal skeleton model: docs/model-requests.md `prop:skeleton-animal-lying`). Registry: `skeleton`, `skeletons` now alias `corpse`.

By hand: the Small Cave 966/967 (space:small-cave-3, Lhun Valley under Ered Luin): carcasses, a skeleton, a body, bones, a pile, rubble
(tools/place_by_hand/feat283_bone_cave.json). Other candidates of the search: Wolf Den 704, Damp Cave 788 (small bones of rodents), A Murky
Tunnel 16430 (a cavern strewn with skulls and bones, in the Lorien-side mountains).

## Acceptance

- Rooms whose reading says body/bodies/corpse, skeleton/remains of a person, carcass/dead animal draw the matching model.
- The cave 966 shows the hand props, nothing floating or in a doorway.

## Validation

tools/props_bake.sh, a Light capture of room 966, plain tools/quick_gate.sh.

## Decisions and evidence

Look chosen by words in the bake (the reading is the source, words_fill stays false); decided on the ticket, 2026-11-15.

## Handoff / resume

Updated: 2026-11-15
Commit: see branch feat/corpse-words
Implemented: rule, rules.json appearance, registry aliases, hand spec
Validation: see the report
Next action: land
Blockers / unverified: none
