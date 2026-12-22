---
id: "FIX.736"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.797"
superseded_by: "FIX.797"
closed: "2026-12-12"
---

# FIX.736 — Layout hand house models never take the newer model house_waves gives (24 rooms)
## Goal and scope

Found by the cities track, 2026-11-30, while installing the elven cottage (FIX.734). 24 rooms have a hand `house_model`
(place_by_hand's layer) that is older than the model house_waves.json now gives their building, and the new model never
reaches them. Tents are drawn as Hut_Round where the rows say Large_Tent. Tree homes are drawn as Timbered_House or
Village_Timber where the rows say Treehouse. Barns are Barn where the rows say Large_Barn. Ruins have the wrong ruin.

Source: `tools/house_spaces.py` `write_in_place()` writes a building's model only `if "house_model" not in line`. A room
the waves gave a model once keeps that model, even after the waves re-pick it (`house_waves.py` `kept_answers()` keeps an
answered row, and `retyped()` on fix/elven-cottages-apron re-picks it). A hand model and a wave model are not told apart.

Fix at the source (AGENTS principle 1): `write_in_place()` replaces a `house_model` it wrote itself (a model of
`wave_models()`, or a line with the waves' origin) with the building's current model, and leaves a model a person chose by
hand. Add a rule test so that a wave-written model always follows its row.

Owned paths: tools/house_spaces.py, tools/house_waves.py, place_by_hand's layer (rewritten by the tool, never by hand).
Related: FIX.734 (the elven models; 5 rooms below wait on it), FEAT.271.

## The rooms (room, name | drawn now -> the row's model)

List: storage/cities-icons/elven/layout-model-drift.txt (2026-11-30).

- 119764 The Chamber of Secrets | Timbered_House.glb -> Elven_Cottage.glb
- 13787 A Large Tent | Hut_Round.glb -> Large_Tent.glb
- 110638 Fish Shop | Village_Timber.glb -> Elven_Cottage.glb
- 113200 Crude Tent | Hut_Round.glb -> Large_Tent.glb
- 104072 Ruined Barracks | Ruined_Stone_Cottage.glb -> Ruined_Cabin.glb
- 113201 Inside a Large Tent | Hut_Round.glb -> Large_Tent.glb
- 110566 The Wavecrest Tavern | Timbered_House.glb -> Elven_Cottage.glb
- 105511 A Ruin under a Wide Tree | House_Ruined.glb -> Ruined_Stone_Cottage.glb
- 110630 Well-kept House | Village_Timber.glb -> Elven_Cottage.glb
- 119050 Stinking Pit | House_Ruined.glb -> Ruined_Cabin.glb
- 11315 Large Lovely Home | Timbered_House.glb -> Treehouse.glb
- 3956 In an Overgrown House | Timbered_House.glb -> Ruined_Cabin.glb
- 117867 Pipeweed Barn | Barn.glb -> Large_Barn.glb
- 11311 General Store | Village_Timber.glb -> Treehouse.glb
- 110723 Large Barn | Barn.glb -> Large_Barn.glb
- 119049 Dilapitated Outhouse | House_Ruined.glb -> Ruined_Cabin.glb
- 105510 Blackened Walls | House_Ruined.glb -> Ruined_Stone_Cottage.glb
- 1020 Old Ruins | Numenorean_Tower_Ruined_Shell.glb -> Ruined_Stone_Cottage.glb
- 93651 Inside a Small Stone Building | Timbered_House.glb -> Ruined_Stone_Cottage.glb
- 11318 Baker's Home | Village_Timber.glb -> Treehouse.glb
- 11317 Home within the Trees | Timbered_House.glb -> Treehouse.glb
- 21932 Thatched Workshop | Village_Timber.glb -> Elven_Cottage.glb
- 11326 House in the Trees | Village_Timber.glb -> Treehouse.glb
- 3974 Inside the Old House | Timbered_House.glb -> Ruined_Stone_Cottage.glb

The five Elven_Cottage rows (119764, 110638, 110566, 110630, 21932) follow FIX.734's new model, not the old remesh.
93651 is one of the user's three no-model rooms. The user decided them on 2026-11-30 (the Coordinator relayed): "unless they are
big, then construct out of models". The cities track takes 93651, so that decision rules it, not this ticket's row.

## Acceptance

- Every room whose `house_model` came from the waves draws the model its building's current row gives.
- A model a person set by hand stays as it is.
- Running `write_in_place()` twice changes nothing the second time.

## Validation

Unit test of write_in_place() on a small layer: a wave model is replaced, a hand model is kept, and a second run is a no-op. Then
quick_gate. Needs a bake (the layer feeds the bake). Pictures of a tent (13787), a tree home (11317) and a barn (110723)
after it.

## Decisions and evidence

- The Coordinator, 2026-11-30 evening: file it as a FIX for the cities track, P1.

## Handoff / resume

Updated: 2026-12-01 (Europe/Riga)
Branch: fix/sentry-box-93651 (with MAPEDIT.1320, the sentry box 93651)
Implemented: one rule of who owns a room's hand `house_model`, `tools/house_spaces.py` `wave_written()`: a model of
`wave_models()` that no place_by_hand spec wrote (no applied listing names `rooms map:ID house_model`, `hand_models()`) is
the waves' own. `write_in_place()` (through `place_in_place()`) gives such a room its row's model of today and keeps a
person's; `moved_rows()` drops only the waves' own; `place_by_hand.py` apply lets a spec's `house_model` take the place of
the waves' own (`waves_model()`), and still refuses over a person's. `house_spaces.py --in-place` was run: the drifted rooms
now carry their rows' models: 18 rooms (93651 excepted: its hand spec, MAPEDIT.1320, chose Stonewatch_Tower; a second
run changes nothing). The five Elven_Cottage rooms (119764, 110638, 110566, 110630, 21932) are unchanged: main's wave rows
still name their old models; once FIX.734's rows land, `house_spaces.py --in-place` gives them the new one by this rule.
Left out on purpose: the same run also writes `house_join` [mume:4631965, mume:6528784] on space:the-catacombs (a pending
`joins` row, not this ticket's); that hunk was taken out of the branch.
Validation: tests/test_house_model_owner.py (a wave model is replaced, a hand model kept, a second run changes nothing; a
spec takes a wave model only); the branch's quick_gate.
Next action: the coordinator's package and bake; pictures of a tent (13787), a tree home (11317) and a barn (110723).
**The user wants to see 93651 (MAPEDIT.1320) in acceptance after landing.**
Blockers / unverified: no bake, no pictures yet. NEEDS BAKE.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/sentry-box-93651
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Covered by FIX.797 (2026-12-02)

This defect is one case of root-cause ticket FIX.797, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.797's proof must cover: when FIX.797 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.797

A hand house model case of the one model record per place. Closed 2026-12-11 in the Track C triage: duplicate of FIX.797.
