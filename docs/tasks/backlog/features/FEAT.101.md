---
id: "FEAT.101"
kind: "feature"
status: "done"
priority: "P2"
area: "assets"
legacy_id: "FEAT.101"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.101 — Animation gaps: where missing clips could come from (a list for later, nothing to spend)
## Goal and scope

The gap list of [the animation library](../../../current/animation-library.md#gaps): two-handed parry, more
knockdowns and falls, ladder mount/finish and rope climb, door opening, more hits and deaths, backstab, axe and
hammer swings, self casts, mounting and mounted swings, lockpicking, mining with a pick, diving, dual wield,
crossbow. Sources: Meshy preset animations (3 credits a clip on a Meshy-rigged carrier body, 5 for the rig; no
fingers; baked onto the library rig via `RetargetedBody.MESHY_BONES`), Meshy text-to-motion (10 credits prime, 3
swift) for what no preset has, Mixamo (fetched by hand, free), or the paid UAL tier (FEAT.64).

## Acceptance

- Each filled gap's clips are in a pack (`data/animation_packs.json`), the inventory and a library pool.
- Provenance recorded; raw downloads in keep/.

## Validation

`tools/animation_library.py` shows the gap gone; the lab on a finger body and a Meshy body (on request).

## Decisions and evidence

- The user, 2026-10-23: the library was to link the clips we have to the skeletons for later use, not to spend
  Meshy credits. Parked as a reference list; nothing is bought or generated unless the user asks.
- Meshy presets that match gaps (3 credits each, if ever wanted): Two_Handed_Parry, Sword_Parry,
  Sword_Parry_Backward, Knock_Down, Fall1-4, Climb_Attempt_and_Fall, Ladder_Mount_Start, Ladder_Climb_Finish,
  Climb_Up_Rope, open_door, Hit_Reaction, Head_Hold_in_Pain, Dying_Backwards, Shot_in_the_Back_and_Fall,
  Charged_Axe_Chop, Heavy_Hammer_Swing, Charged_Spell_Cast. None for mounting, lockpicking, mining or diving.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
