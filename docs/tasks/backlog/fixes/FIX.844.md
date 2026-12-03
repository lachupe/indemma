---
id: "FIX.844"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "1073808a8d3b 2026-12-03"
stage: "shots"
stage_note: "landed 2026-12-03; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.844 — The player figure draws a lantern it does not carry in the real game
## Goal and scope

The user (2026-12-03, relayed by the coordinator): "So nit render the lantern on a figure in real game, may be unless char is holding a
lantern for real. Other light sources are magic staff, red ruby (on belt for example)".

In the real (online) game the player's figure drew the trial's lantern (FEAT.373, map_explorer) whatever the character carried. Now the
figure's carried light comes from MUME's equipment listing (MMapper.Char.Equipment): the thing used as light (MUME's light slot), or a
light held or worn on the belt, drawn as what it is by the item catalogue's kind (data/items/categories.json): a lantern, a torch, a staff
whose head glows, a gem glowing in its colour (a red ruby red); on the belt at the hips, else in the hand. Nothing used as light, nothing
drawn. Offline and in the demo, before any listing, the trial's lantern stays (INDEMMA_TRIAL_LANTERN=0 still takes it away).

Owned paths: src/runtime/bodies/carried_light.gd (the one owner), EntityView.set_carried_light(), BodyProps (belt mount, gem, glowing staff
head), RoomOccupantsBodies.set_player_equipment(), EquipmentDoll.dress_figure().

Fact and owner: new: figure.carried_light (src/runtime/bodies/carried_light.gd:of).

## Acceptance

- Online, a character with no light in its equipment shows no lantern; one using a lantern, a torch, a staff or a gem as light shows that
  thing; a light on the belt hangs at the belt. The paper doll shows the same.
- Offline and in the demo the trial's lantern is as before.

## Validation

tests/carried_light_smoke.gd (fast tier): the rule on made-up listings and the carried light's mount on a built figure (replaced, removed,
kept through rebody). quick_gate.

## Decisions and evidence

- The light pool (MapLighting.lantern_need(), FEAT.373's trial light wherever the sun does not make one needless) is a separate thing and is
  kept as it is (the coordinator's reading). Open for the user: should the pool also follow the equipment online (no light carried: no
  pool, only MUME's light symbol)?

## Handoff / resume

Updated: 2026-12-03 (Cities)
Commit: fix/held-light
Implemented: CarriedLight.of() decides; EntityView.set_carried_light() draws one at a time; the explorer starts with CarriedLight.TRIAL; the
equipment listing (world figure, its ghost, the doll) replaces it.
Validation: see the branch's hand-over.
Next action: gate, PLEASE LAND.
Blockers / unverified: no live check with the character (the user is away; live tests need the user).
