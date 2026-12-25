---
id: "FEAT.117"
kind: "feature"
status: "done"
priority: "P3"
area: "presentation/lighting"
legacy_id: "FEAT.117"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.117 — Lighting overhaul: a place is lit only by the sun, the player's light, a fire or another source, else dark; read from the prompt's light char; races that see in the dark

## Request

The user, 2026-10-26, on the trial's picture page (6497 after; the cliffs and mist "genuinely great"): "File a ticket though -
complete overhaul of the lighting system. Either the player has light or not. Or some fireplace, or sun or something else - has to
provide light. Otherwise it's dark. And this is controlled by prompt * or o or ! chars - read the help files, make sure it is
parsed and use it. Do not forget about races who can see in the dark."

## Known so far (coordinator, first look; verify before building)

- MMapper parses the prompt's light into `PromptFlagsType` LIT_ROOM / DARK_ROOM (`MMapper/src/map/PromptFlags.h`, with fog and
  weather), and rooms carry a `LightType` (`RoomLightEnum`). Check what reaches Indemma (`docs/specs/mmapper_frontend_protocol_spec.md`
  names Event.Darkness, Event.Sun, Event.Moon) and wire any missing part end to end, the parsing in MMapper.
- MUME's help files (prompt, light, infravision / races) say what each prompt char means (the user names `*`, `o`, `!`): read them
  first and record the table here, with the output-depends-on-settings caveat.

## To do

1. The rule: a room is drawn lit only when a source lights it: the sun (outdoors by day, the prompt's char), the player's or
   others' light, a fire or lamp in the room's words or props; otherwise dark. The prompt char is the truth for the current room.
2. Races that see in the dark (infravision per MUME's race help): a seen-in-the-dark look rather than a black screen.
3. Readable play stays first (no view the player cannot read): what "dark" looks like is a design question for the user, with
   a picture page before landing.

## Local darkness when the cast was missed

User, 15 December 2026, Sound session

> Darkness spell has an area effect quite visible in general, which we do not support yet - it reduces the light in the area. something like 3x3 area and it is hard to notice except for prompt o symbol during the day (and night?) where usually it is light...

> The problem is, if we miss the moment of casting, it is hard to notice and show properly

## Goal and scope

Show the light the character currently experiences even after walking into an existing effect or
reconnecting. Keep the distinction between room light, a spell impact and the Darkness over Arda.
Coordinate with [spell audio and reset](../fixes/FIX.1161.md) and [carried light](../fixes/FIX.844.md).

## Acceptance

- Enter a normally sunlit room after a cast was missed. With `o`, show readable darkness there even
  with no casting event. A subsequent `*`, `)` or `!` restores sunlight, moonlight or artificial light
  respectively. Preserve dark vision and the earlier requirement for a picture review.
- An ordinary unlit room at night or underground can also report `o`. Never manufacture a spell,
  play a late impact, change a carried item's state or darken the entire sky from that observation.
- Where the extent is uncertain, distinguish observed rooms from unknown neighbours. A single dark
  room does not establish a centre, a square boundary, a cause or an expiry time. Leave the permanent
  map unchanged. Clear transient observations at session end.

## Validation

Extend `weather_smoke`, `carried_light_smoke` and `lighting_smoke` with a daytime entry,
a vitals update without light, another dark room, a return to light, and a reconnect with a state
snapshot. Compare the same route at night and under world Darkness. Check `spell_sounds_smoke`
for silent entry. Compare whole-room views on both sides of the boundary. With permission, record
a witnessed cast and a later arrival separately, including room changes, prompt symbols, time,
carried lights, weather and recovery. Confirm whether neighbouring rooms and nights differ.

## Decisions and evidence

- [MUME prompt help](https://mume.org/help/change_prompt) and [darkness help](https://mume.org/help/darkness),
  saved copies checked 15 December 2026. Caster power affects both range and duration. The spell
  can also drain held lanterns and torches. The user's approximately 3×3 example is observational.
  The actual geometry, night behaviour and reliable spell-specific messages remain unverified.
- `Char.Vitals.light` is read by `WeatherState.on_vitals`. The [protocol](../../../specs/mmapper_frontend_protocol_spec.md)
  sends changed fields and replays merged state on reconnect. An omitted field is no new observation.
  An unchanged glyph across movement cannot by itself locate the edge of an area.
- Currently `MapLighting.lantern_need` (fact `room.light`) feeds the character's light pool in
  `SkyModel`. Both daytime sun and darkness can set that pool to zero. This does not dim daylight
  across the room. `WeatherState.on_darkness` separately tracks world Darkness.

## Handoff / resume

15 December 2026 · Evidence and acceptance recorded. No visual implementation or live play yet.
First reproduce late arrival with known room and light updates, including their order.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
