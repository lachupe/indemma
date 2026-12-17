# 0120 — Flags from MMapper are game facts: used as given, never inferred from or overridden by the text
Status: accepted
Date: 2026-10-02; DARK 2026-10-04   Decided by: the user
Tags: mmapper, readings, data

## The user's words
> If we get this flag from the MMAPPER, i would not interfer with it. It might be that we get it directly from the game and game exit settings when playing a troll or so. No point trying to realise it from the desc.
> Are there any other flags we try to prove? Like doors breakable or nobreakable, exit existing or not etc. Things like that coming from mmapper are based on hard facts.

On readings that called a SUNDEATH room covered: "Well, it IS sundeath, but probably the sun is less visible. So, take this over for lighting effects, but not for sundeath handling."

On DARK, 2026-10-04: "DARK flag means that there is no sunlight, that the room is genuinely dark. If you come without light (campfire, stone fireplace etc) you see nothing as man, elf etc. Orcs do see in such rooms, orc fight better in such places etc. But if the description says lamp or lantern or fireplace - add them, with light source."

## Context
In the zone pilot 151 Trollshaws forest rooms read as under a canopy, 86 of them flagged NO_SUNDEATH.

## Decision
- Every fact MMapper supplies from the game (sun exposure, light, deathtraps, door and exit flags, whether an exit exists, mob
  and load flags) is used as given; it is not inferred from the description and not overridden by readings, overlay entries or
  rules built on the text. No reading prompt or overlay entry reconstructs it.
- A flag that seems missing or wrong is put to the user, not patched from the description.
- The flag decides the mechanic; a reading that disagrees (cover, dimness) is kept as a look, for lighting and atmosphere.
- DARK means no daylight and sight by race; a lamp, lantern, torch or fireplace the words place is still drawn with its light.

## Why
Flags from MMapper are based on hard facts from the game.

## Sources
The coordinator's notes, 2026-10-02 and 2026-10-04; docs/decisions/current-project-decisions.md "Overlays, readings and the land".
