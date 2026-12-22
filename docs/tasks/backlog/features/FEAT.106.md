---
id: "FEAT.106"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
legacy_id: "FEAT.106"
owner: "unassigned"
closed: "2026-10-24"
---

# FEAT.106 — A space's seed and placing order by stored numbers, not the id before the rekey (FEAT.83 follow-up)
## Goal and scope

Since FEAT.83's rekey (step 3) the ties of the placing order (LayoutPlacement.placing_order()) and every look a space
seeds (entrance models, smials, towns, rock caps, a ruin's broken piers, a hall's ceiling, cave corners) go by the id the
space had before the rekey: SpaceSchema.order_key(), through data/overlays/space_ids.json `was`. Seeding by the new id
would change those looks (room fingerprints and node dumps differ) and may move a neighbour where two spaces tie.

Store a seed per space instead (a number, no room in it): in found.json for the rules' spaces (the found tool writes and
carries it; only the found writer writes found.json) and in the hand layer for a hand's own, minted once for a new space.
Then order_key() and `was` go; space_ids.json keeps `ids` only for reading a user's file of schema 3 or older.

## Acceptance

- No look and no tie read an id; space_dump --all/--nodes and room_fingerprint --against 0 differences (the seed is the
  old id's hash, so the identity holds); `was` gone from space_ids.json.

## Validation

found run proposes nothing after the seeds are stored; the space smokes; quick gate.

## Decisions and evidence

- 2026-10-24, FEAT.83 step 5: kept out of step 5 because the seed must be written into found.json by the found tool and
  carried through its matcher, which is a data change of its own (DESIGN.md "As built in step 5a" and "in step 5").
- 2026-10-24, FEAT.105 cleanup (branch feat105/no-old-way): stopped before building, because a stored number cannot keep
  today's draws. The id before the rekey (SpaceSchema.order_key()) is not only hashed alone: the looks hash strings made
  with it -- TownModel.walled()/village() "town:" + id and "village:" + id, Smial.build() "smial:" + id and id + ":worn",
  SmialModel.choose() id + ":" + n, MapRoomView's ruined pier "corner:<id>:<corner>" through WallKitRule.mixed(),
  RoomCeiling's hall names -- and LayoutPlacement.placing_order() and LocalSpaceRoot's claim order compare the ids as
  strings. A number (the old id's hash) in their place gives other strings, so Bree's and every walled town's houses,
  the Shire's smials, a ruin's broken piers and the order of tied spaces reshuffle (seeded looks, no layout rule). Options
  for the user: (a) a stored number, accepting the reshuffle once (one capture round of towns and smials); (b) store the
  old id's text as an opaque `seed` string in found.json and the hand layer (draws unchanged, but the old id stays as
  data); (c) leave order_key() and `was` as they are. space_ids.json `ids` stays either way for reading a schema-3 file.

- 2026-10-24, the user chose (a): "Reshuffle of simple items once is ok." Built on branch retire/pandora-seeds (after
  FEAT.109): a space's `number` (OverlaySchema SPACE_FIELDS and FOUND_SPACE_FIELDS), minted once for the 1444 stored
  spaces in the sort order of SpaceSchema.order_key() (the `was` table), so every tie the placing order and the claims
  settled they settle alike: 1215 in found.json (the rules' spaces), 229 in layout_hand.json (a hand's own).
  SpaceSchema.number_of(), seed_of() (the number as the seed text, the id only where none is stored) and precedes()
  replace order_key(); readers: LayoutPlacement.placing_order(), LocalSpaceRoot (rock tint, RockMass, the claims),
  PortalIcon (TownModel.walled()/village(), SmialModel.cosy()/choose(), Smial.build(), the grain), EntranceModels.chosen(),
  MapRoomView's ruined pier corner, RoomCeiling's halls. space_ids.json `was` removed (`ids` stays: readings_places.json
  and users' files of schema 3). Minting: found_tool.gd carry_numbers() (a kept space carries its own, a new find one past
  the highest of found.json and the hand's layers; matched_rules() gives them to the run's layout); place_by_hand.py
  (a spec's new space no file numbers); OpsMembership.seed_entry() (snew, ssquash, sinto, ssplit). tools/space_numbers.py
  `next` and `check`. The rules' computed and live-area paths take found.json's numbers by id
  (SpaceRules.adopt_found_ids(), carry_numbers()), and SpaceRules.same_space() leaves `number` out, so found_equivalence,
  found_live_area and found_fresh hold. Gate: tools/quick_gate.sh with 22 smokes, passed.

## Validation (2026-10-24)

- Against the branch before it (fcf85d9d2): space_dump --all 0, --walker 0, --discovery 0 (no position, frame, size or
  Portal changes); --nodes 86 differences in 83 spaces and 3 side doors, looks only: rock caps, entrance models (house,
  thicket, hut, gate looks: Timbered_House, Tudor_Cottage, Residential_House ...), the walled towns' and villages' houses
  and roofs, the smials' models (Hobbit_Dome_Hole), their ground and brush. room_fingerprint: 241 of 2939 rooms, looks
  only: a ruin's broken piers (corner vs corner-broken), wall-ruined variants and the walls' heights beside them, the murals
  shifted along their walls with them. Logs storage/tmp/feat106/{before,after1}.
- found run after the numbers: diff 0 entries, the migration and step 5/6 checks hold, status fresh (header only).
- Captures (Xvfb, off screen): storage/tmp/feat106/shots-{before,after}/ (8 views: rv-bree-gate-orbit, rv-roads-bree-east,
  bree-far, rv-hobbit-hole, rv-hobbiton-fields, shire-far, hobbiton-bridge, rv-mirkwood-ruins). Changed pixels in the
  Shire views, the bridge view and the Mirkwood ruins; the Bree views show no visible change (its town model is not in them).

## Handoff / resume

Updated: 2026-10-24 (+02:00)
Commit: branch retire/pandora-seeds
Implemented: stored numbers, order_key() and `was` gone.
Validation: above; quick gate.
Next action: none.
Blockers / unverified: the release bake not run here (the coordinator's).
Proposed TODO / changelog text: FEAT.106: a space's stored number seeds its looks and settles ties; order_key() and
space_ids.json `was` gone (one reshuffle of simple looks: towns' houses, smials, a ruin's piers, rock caps).
