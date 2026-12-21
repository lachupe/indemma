# 0496 — Fornost: the town, the ruins west of it and the Old Castle on its own hill
Status: accepted
Date: 2026-12-21; decisions of 2026-11-28   Decided by: the user
Tags: instances, special-places, models, walls, culture, entrances, land   Tickets: MAPEDIT.1107, MAPEDIT.329, MAPEDIT.34, MAPEDIT.29, FIX.370

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- "This is a ruined numenor or dunedain castle. We need proper walls everywhere. No city house roofs."
- "old castle is in western room, close to the fornost city, but not inside"; "Hill stops at ruins"

## Context
The 52 ruin rooms were a miniature squeezed into two cells, which broke walls, ways and heights. The town's icon held a citadel although the
rooms' words put the castle on its own cliff.

## Decision
**Ruins west of the palisade** (`space:a-space-in-fornost-1`, MMapper space 13322210) (from 0147)
- An instance of their own, not a miniature: the 52 rooms from West of the Wooden Gate 3933 to the Sloping Path 3985 with the Field under
  Grey Peaks 116756, plus four cellar rooms (3982, 3981, 3946, 3945) taken from Fornost Erain's frame. The city keeps every other room.
- The one way in from the world, 116769 west to 116704, is its open entrance from the west. The palisade gate (3933 east to 3902) is a way
  between two instances.
- A ruined Dunedain or Numenorean place, for every room and the cellars: ruined pale ashlar walls everywhere, no town-house roofs, no wattle
  fences, no bush rows.

**The Old Castle** (`space:the-old-castle`)
- An instance of its own, 45 rooms, entered from the ruins (3985 east to 3986) as well as from outside. (from 0147)
- Its outside icon (`gem.fornost-old-castle`) stands on the hill cell (217,-28), between the ruins and the town: the gate wall facing west
  down the old road, the dike dug in front with a deck across, the citadel's tall tower behind in the north-east as the tallest thing of
  Fornost, and pale Arnor walls round the rest, broken where the rooms say. (from 0155)

**The ruins' outside icon** (`gem.fornost-ruins`) on (216,-27) and (216,-28): the old city wall's north-west corner, the breach, ruined
runs, roofless houses and an open way in from the west, on the north cell (from 0147), with no door and no gate. No town-house roofs, wattle
or bush rows. (from 0155)

**The town's icon** (`gem.fornost-town`, cell (218,-28)): walls, towers, gate, square and barracks only. No citadel. (from 0155)

**Land** (from 0155)
- The land is shaped to the icons (ADR 0151), not the models fitted down. The castle's bed is at the castle hill's height. The ruins' bed is
  narrower than its cells so the hill rises from it.
- A castle's dike before its gate is the land's, dug under the gem's bed (`ditch` on the hand row), not a model.

## Why
The miniature was too small, and the place is a ruined castle. (from 0147) The rooms' words put the castle on its own cliff. (from 0155)

## Consequences
- Wall dressing per complex: ADR 0104. Large icons are built from parts: ADR 0088.
- Open: ADR 0151's rule in the fit check (a hand gem row could still fail R1-R8 and fall back), and the insides of both instances
  (battlements, ruined walls, roofless houses). (from 0155)

## Replaces
- 0147: carried. Dropped: "the castle hill with gate and round tower on the south one" (replaced by 0155); the note that found.json needs a
  refresh and the removal of the land hold LH.7 (done work).
- 0155: carried whole.

## Sources
The tickets above; data/overlays/gems_hand.json; tools/place_by_hand/hand_mapedit.1107_fornost_west.json;
data/props/meshy_kits/fornost-ruins-1128.json.
