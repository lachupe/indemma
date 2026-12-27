# 0570 — No no-ride sign stands at a way into a house
Status: accepted
Date: 2026-12-27   Decided by: the user
Tags: ways, houses, signs   Tickets: FEAT.809, FEAT.11

## Evidence
The user's request of 2026-12-27 at room 9548 (FEAT.809): "For now, just remove no-rides away from infront of every house".

## Context
FEAT.11 (2026-10-17) put a sign at every exit MMapper calls no-ride. Most houses take no mounts, so in a village nearly every
door had one.

## Decision
A way into a house has no no-ride sign, whatever its direction. A house is a room that stands in a building (the layout's
`buildings.keys`), or in a place whose way in is drawn as a house, hut, tower, dark tower, chapel or legend's home (fact
`space.kind`). Every other no-ride way keeps its sign, and a house way keeps its other signs. The exit list, the tooltip and
the riding warning say no riding as before.

## Why
The user's words: rideable doors are to be told by being "obviously bigger", not by a sign at each door that is not.

## Consequences
Changes FEAT.11's answer 4 for houses only. The game decides it (`RoomExits.sign_kinds()`, fact `way.no_ride_sign`); no bake.
Open: the bigger doors of rideable houses, a later step the user named.

## Sources
FEAT.809, FEAT.11, `tests/sign_kit_smoke.gd`, `tests/house_marks_smoke.gd`.
