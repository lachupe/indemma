# 0568 — Beorning walls no words name are log walls, and a broader builder word takes the place's closer one
Status: accepted
Date: 2026-12-27   Decided by: the worker on FIX.1994, from the user's report
Tags: houses, walls, people, bake   Tickets: FIX.1994

## Evidence
The user's report on a house of the Beorning village, 2026-12-27: "And this house inside - uses old wall kit?"
The room's words: "This simple abode exemplifies the typical Beorning home."

## Context
The interiors of the village drew the Mannish stone kit: a Beorning's kit culture is Mannish, and many rooms were Mannish
altogether because an older room or house reading said the broader word inside a village read as Beorning.

## Decision
- A room reading or a smaller place's reading that names only the people a closer word is sized as ("mannish" for
  Beorning or Rohan) takes the closer word of the place around it (`bake/inputs/folk.py`). The hand's word stays.
- A Beorning room whose words name no walls, and that would wear the Mannish kit, wears the log wall look and no kit
  (`bake/room_rules/room_facts/look.py`). Stated walls and a hand's kit stay.

## Why
Every Beorning house outside is log built; its inside should not be Mannish stone.

## Consequences
Refines ADR 0231. Shows after a bake that reruns the people step.

## Sources
FIX.1994, tests/test_beorning_walls.py, tests/test_folk_people.py.
