---
id: "FEAT.374"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.374 — Light sources: carried lanterns, torches, staves; campfires and lamps in rooms
## Goal and scope

The user, 2026-11-27, during the bounce light trial (FEAT.373): "We need to support light sources - campfires, staves and
lanterns etc." Light comes from what gives it, not from MUME's light symbol alone:
- carried: what the character (and others in the room) hold as a light -- lantern, torch, a glowing staff -- read from
  MMapper's equipment data (the "used as light" slot), drawn in the hand (BodyProps "light") with a real light on it;
- placed: campfires, braziers, hanging lamps, lamp-posts named by the room's words or props, each with its own light.
Until then FEAT.373 gives the player a lantern for the trial (`GraphicsSettings.trial_lantern()`,
`INDEMMA_TRIAL_LANTERN=0` off); this ticket replaces that with the real source and removes the trial switch.

## Acceptance

- The player's light shows only when MUME's data says one is held and lit; its kind picks its look and colour
  (torch warmer and flickering, lantern steady, a staff's glow cool).
- Others' held lights light the room too (with a budget of lights near the camera).
- Placed fires and lamps light their surroundings; each keeps its reason (prop provenance).
- Readability: the light adds, never leaves the view darker than today's fills.

## Validation

Unit tests on the equipment-to-light mapping; off-screen captures at night and in a cave, with and without a light.

## Decisions and evidence

- Parsing stays in MMapper (equipment arrives as `MMapper.*`); check what the light slot carries before designing.
- Open questions: none yet.

## Handoff / resume

Updated: 2026-11-27 Europe/Berlin
Commit: none
Implemented: nothing; FEAT.373 holds the trial lantern.
Validation: none
Next action: read the equipment package for the light slot.
Blockers / unverified: after FEAT.373's pictures.

## Refresh 2026-12-22

Mostly built by FEAT.610 (town lights, torches, carried light; done). Left: lights held by others in the room, and removing the trial lantern (`INDEMMA_TRIAL_LANTERN`, src/runtime/render/graphics_settings.gd:50). "After FEAT.373's pictures" is void, that trial is closed.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
