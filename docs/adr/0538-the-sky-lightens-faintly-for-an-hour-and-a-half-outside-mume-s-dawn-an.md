# 0538 — The sky lightens faintly for an hour and a half outside MUME's dawn and dusk
Status: accepted
Date: 2026-12-23   Decided by: the user (via the lead session)
Tags: rendering, art   Tickets: FIX.637

## Evidence
- 2026-12-23: "Add blue hour", in answer to: should the sky lighten a little during the 1.5 hours before MUME's dawn and after its
  dusk, faintly, although MUME still calls it night.

## Context
The world's light followed MUME's own dawn and dusk hours only, so hour 5.2 was lit exactly as midnight and 19.2 as night with a little
warm colour. The ticket's note of 2026-12-17 recommended leaving it so.

## Decision
1. For 1.5 hours before the dawn hour and after the dusk hour the sky, the ambient light and the distant map lighten, by at most a
   quarter of the way from night to day. The share runs into the dawn and dusk hours without a dip.
2. It only adds light. The middle of the night and noon stay as they were. In the month with dusk at 22 the hour and a half
   ends at half past midnight, so midnight itself is still a little lighter there.
3. The hours stay MUME's: `phase()`, `ticks_to_night()` and `Event.Sun` do not change, and nothing that asks whether it is night does.
4. The sun, the moon, the carried light and the glow of windows and lamps do not follow the blue hour.

## Why
The user wants to see twilight. The carried light would have dimmed with a brighter hour, which would darken the view at play.

## Consequences
- Overrules the recommendation in FIX.637's note of 2026-12-17.
- The curve and its size (1.5 hours, a quarter) are starting values until the user has seen pictures.

## Sources
FIX.637; `src/runtime/session/world_clock.gd` (`twilight()`), `src/runtime/render/sky_model.gd` (`outdoor()`);
`tests/twilight_light_smoke.gd`.
