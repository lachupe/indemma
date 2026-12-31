---
status: current
checked: 2026-12-30
---
# Looksmaxing a settlement

Use the [place skill](../../skills/map/indemma-looksmaxing/SKILL.md) with the
[track check](../../skills/session/indemma-track-check/SKILL.md). The outcome is a place the player can
recognise, navigate and understand from the landscape, its buildings and the ways between them.
A prop count cannot establish that outcome.

## Start with the player's route

Read the zone brief, earlier studies, decisions, tickets, request pictures and room words, including
the surroundings, upper levels and water below. Record the latest direction where accounts disagree.
Keep original observations, inferences, design proposals and approved decisions distinct.

Write a sentence describing the place and a short walk that would reveal it. Draw the plan from words
before comparing the map. Include the approach, skyline and landmarks. Draw a section where height,
water, visibility, stacked rooms or cover matter. Mark viewer position and facing. Show both sides of
a boundary. Distinguish the outside miniature from the full-size instance.

## Connect the evidence

On the first reading, [connect facts across rooms](../../skills/map/indemma-looksmaxing/references/read-and-study.md#connect-facts-before-choosing-assets).
Ask what has to follow if two statements are both true.
For every defining relationship keep one row in the study, linked to the active ticket or its owner.
Use this small table again after integration. Ordinary details can share a row.

| Evidence and decision | Consequence on screen | Current owner and gap | Proof |
|---|---|---|---|
| Bree 117672 rises east toward 117673. Homes 117696 and 117697 are in the hill. | The walk climbs toward a level play area. A shared ridge surrounds the two entrances. | Compare the ground solver, building plan and separate cutaways. A turf mesh proves only the roof exists. | Climb from 117090, look east, enter and return through each door. Look south for the Pony roof. |
| Fornost 3947 uses the city wall as its north wall. | One wall has an inside and an outside. Its empty east doorway remains open. | Compare the room's enclosure with the defensive ring, including who hides each face. | View from the room and outside, then cross the doorway. |
| Tharbad 11530 is above 11595. | The same stone deck reaches the banks above a usable water route. | Compare bridge supports, bank heights and the lower route. | Cross both ways and view the underside from the water. |

A row can be **observed**, **contradicted**, **unverified** or **superseded**. Name the build and
evidence for an observation. A missing camera means unverified. A superseded row points to the
replacement decision and surviving requirements. Keep unverified relationships in the plan even
when a related patch lands.

## Give the place an illustrated card

Route House Kit prompts through the lead to the TripoAI session on the edit machine. Keep each
original with its prompt in the knowledge study's `pictures/` directory. Record what the painting
suggests and which details the words actually support in `pictures.md`. Check the image for spoilers.

Use one entry in [places.json](../../data/places/places.json) per named place. Give it a unique
`slug`, a display `name`, a credited WebP in the private zones pack under `assets/zones/places/` (`image` and `credit`), and a
`text` array of short paragraphs. Start with a detail a traveller could recognise, then tell the
place's story from the room words. Keep the generation record and distribution status in asset provenance.

- For one room or a small group, list its stable room keys in `rooms`. Use the keys on the seed's
  `room` lines. Bare map numbers can coincide with unrelated server IDs.
- For an instance, add its layout `space`. List the rooms needed for direct live lookup too.
- For each public entrance add an `approaches` entry with the outside key in `room`, the direction
  in `dir`, and the inside key in `to`. Include that destination in `rooms`. Leave approaches out
  where there is no distinct entrance. Never assign the same approach and direction twice.
- Keep a separate interior painting in `room_art.json` for room details when useful.

Check the catalogue with `test_place_book.py`. Exercise the entrance, room menu, current picture,
profile switch and return to ordinary regional art in `place_card_smoke` and `wave5_ux_smoke`.

## Compare the design with the game

1. Trace the actual path from authored data through the bake and runtime selection to the drawing.
   Check dimensions, axes, height reference, resolved room membership, ownership and fallback.
   A generated asset can be bypassed by the active exterior or a special model.
2. Check settlement scale first. Test the slope against the described direction, the river against
   both banks, and the skyline against what the approach and reverse views should reveal.
3. Check one continuous route through the whole arrangement. Include streets, sightlines, ground,
   walls, doors and interior. Keep the game exits, secrets, way clearance and approved views intact.
   A room with an underground back can still need a sunlit public frontage.
4. For an outside miniature, account for every approach, opening, road crossing, defensive work,
   watercourse and landmark needed to recognise the place. Compare the resolved approaches with
   the source exits. Check that the existing site carries one exterior, with continuous ground and
   no duplicate icon or exposed platform. Simplification can remove ornament while keeping these relationships.
5. Repair the earliest incorrect decision. Resolve ground, circulation and building mass before
   surface wear, furniture or planting. Add detail only when it serves a reading, activity or scale cue.

## Verify and resume

Use the same viewpoints before and after the change, and name both builds. For a settlement pass,
keep an outside approach, a distant or high view, a street-level route and a reverse view. Include
the interaction affected by the change. A local repair only needs the views that cover its effect
and the adjacent feature at risk. Use [screenshot verification](landing.md#screenshot-check) and the
[ticket workflow](../agents/issue-tracker.md). Preserve the camera recipe and actual before/after images.
Concept art, source tables and passing geometry tests cannot substitute for these observations.

At review ask whether the relationships are visible together, what still contradicts the place, and
whether a new problem appeared nearby. Keep the smallest useful follow-up. Record the result in
the study, move each ticket by its own evidence, update the plan's next action and resume after questions.
A visual pass can leave optional decoration for later. Broken travel, hidden entrances, floating ground
and missing defining features remain open.
