---
id: "FEAT.117"
kind: "feature"
status: "open"
priority: "P3"
area: "presentation/lighting"
legacy_id: "FEAT.117"
owner: "unassigned"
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

## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>
