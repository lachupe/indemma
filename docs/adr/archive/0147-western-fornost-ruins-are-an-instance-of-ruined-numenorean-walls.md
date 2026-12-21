# 0147 — The ruins west of Fornost are an instance with the Old Castle inside; ruined Numenorean walls everywhere
Status: superseded by 0496
Date: 2026-11-28   Decided by: the user
Tags: instances, miniatures, spaces, walls, culture, entrances   Tickets: MAPEDIT.1107, FIX.370, MAPEDIT.34, MAPEDIT.29

## The user's words
> The miniature is not working. Move everything into either fornost instance or its own. (MAPEDIT.1107, 2026-11-20)

> fornost west zone is still broken, should be an instance (FIX.370, 2026-11-27)

> Miniature is too small here. (2026-11-28)

> This is a ruined numenor or dunedain castle. We need proper walls everywhere. No city house roofs. (2026-11-28)

## Context
The 52 rooms of the ruins west of Fornost's palisade (West of the Wooden Gate 3933 to the Sloping Path 3985, the Field
under Grey Peaks 116756) were a miniature (arrow census A077) squeezed into the two world cells (216,-27) and (216,-28)
(MAPEDIT.29 grew it from one cell). Rooms drawn at a fraction of a cell broke walls, ways and heights (FIX.370). The Old
Castle (45 rooms, MAPEDIT.34) was already an instance of its own, entered from the ruins' Sloping Path (3985) east to the
drawbridge (3986). Two cellars under the ruins were rooms of Fornost Erain's frame: the Empty Basement 3982 (down from
Inside the Fallen Walls 3965) with the Hidden Room 3981, and the Entrance to the Black Dagger Guild 3946 (down from the
Ruined House 3947) with the Guild 3945. Each pair is a dead end reached only through its stair.

## Decision
- The ruins west of the palisade (`space:a-space-in-fornost-1`, MMapper space 13322210) are an instance of their own,
  no longer a miniature. They hold the 52 rooms and the 4 cellar rooms (56), which leave Fornost Erain's frame; the city
  keeps every other room.
- The one way from the world, Grassy Field near Fornost (116769) west to the Aged Pine Forest (116704), is the instance's
  open entrance from the west. Its outside icon stands on the cells (216,-27) and (216,-28): the city wall's corner and
  breach with the open way in facing west on the north cell, the castle hill with gate and round tower on the south one.
- The Old Castle stays its own instance, entered from inside the ruins (3985 east to 3986) as well as from outside; the
  palisade gate (3933 east to 3902) is a way between two instances.
- The ruins are a ruined Dunedain/Numenorean place: ruined pale ashlar walls everywhere, no town-house roofs, no wattle
  fences, no bush rows. This is a standing look for every room of the space and the cellars (see
  [0104](0104-one-wall-dressing-per-complex.md) for how a complex keeps one dressing).

## Why
The user: the miniature is too small here; it is a ruined Numenorean or Dunedain castle, so it needs proper walls.

## Consequences
Supersedes the miniature form of this place in [0023](0023-prefer-instance-over-miniature.md)'s sense (a miniature only
where two or three rooms must fit one cell); [0044](0044-underground-places-are-instances.md) already puts the cellars
in an instance; [0110](0110-a-village-is-one-space.md) one space per place; [0138](0138-new-rooms-join-their-home.md) the
cellars join their home. The hand footprint (MAPEDIT.29) stays as the outside icon's area; the plate-level land hold
LH.7 is removed. The outside icon and the ruined-wall look are drawn in the next steps; the found overlay
(`data/overlays/found.json`) needs a refresh for the four moved rooms.

## Sources
MAPEDIT.1107, FIX.370, MAPEDIT.29, MAPEDIT.34, MAPEDIT.329; `tools/place_by_hand/hand_mapedit.1107_fornost_west.json`.
