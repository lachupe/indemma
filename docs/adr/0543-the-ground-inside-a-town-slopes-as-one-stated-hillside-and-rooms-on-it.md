# 0543 — The ground inside a town slopes as one stated hillside, and rooms on it meet where their floors meet
Status: accepted
Date: 2026-12-24   Decided by: the coordinator (the ticket's brief), from the user's words of 2026-12-24
Tags: heights, layout, land, bake   Tickets: FEAT.763

## Evidence
The user, 2026-12-24, of the ground behind the house at Rivendell: "I like the idea of raising that ground. Please try to slope it."
The lane's room texts: "a carefully built serpentine route", "bends to follow the slope high in the Bruinen valley".

## Context
Inside a town drawn as an instance every room's floor was level and the land between stood in steps of a storey. A lane that
climbs behind a house would have been a stair of rooms or a sheer wall.

## Decision
A town's space may state one `hillside`: lines of heights over its cells, the area they hold in, the rooms that stand on it, the
rooms with a sloping floor of their own over it (`ramps`) and those the ground runs on under (`over`). The floors, the land, the
homes' doors, the walls' feet and the storeys shown all follow from it. A room on it states no height of its own.
Where one of two rooms stands on the hillside, they meet across a side where their floors do, whatever their storeys and the word
of their exit; the way between them is the ground, no stair. A town that states no hillside keeps every byte.

## Why
One statement is easy to move and cannot disagree with itself; heights stated room by room could.

## Consequences
Refines 0018 and 0180 inside a town: the hand's height is a slope there, not one level a room. The rule stands in
docs/contracts/bake-rules.md 5.16, the fact is `town.hillside`. A lane keeps to 17 percent. Open: the storey shown to a walker on a
path whose two ends lie two storeys apart is that of its room, not of the point he stands at.

## Sources
FEAT.763; bake/inputs/hillside_spec.py; bake/layout_py/town_hill.py; tools/place_by_hand/rivendell_hillside.json.
