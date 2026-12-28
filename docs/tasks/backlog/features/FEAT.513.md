---
id: "FEAT.513"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a killed animal lies in its own body, also after leaving and coming back"}
topic_plan: "self"
fast_check: "containers_smoke,occupant_bodies_smoke"
deep_check: "none: the smokes drive the real listing and re-entry"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs"]
landed: "6aa9cc258063 2026-12-28"
landed_work: "6aa9cc258063"
review: {"reviewer": "corpse-review", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "6aa9cc258063", "verdict": "land", "check": ["containers_smoke"], "source": "<storage>/readings/hardening-five-1227/review-513.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "landed": "6aa9cc258063 2026-12-28"}
requests: ["8fedfda870c5f69bf0cdce734dda007f"]
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.513 — Corpse models: most creatures have no corpse model
## Goal and scope

The user, 2026-12-03, from their install on a second Windows machine (a development build; request 8fedfda8, room Cockfighting Grounds (3930)):
"corpse models are still missing! we need some for most creatures?"

A corpse in the room is drawn as a generic object or not at all for most creatures. Decide the corpse look by rule (the creature's own body lying down where it has a rig, a per-archetype corpse model otherwise), so every corpse line has a body; model requests only for the archetypes a rule cannot cover.

Picture: keep/finds/request-pictures/8fedfda870c5f69bf0cdce734dda007f.webp

The user, 2026-12-28, recalled from the live session: "We have a mechanic to place a corpse, and right now its a human corpse. Or rather, when something dies, we let it show fall animation and keep the body for a while as a corpse. But when we leave the room and reenter, the corpse is read and replaced by a generic corpse or a man. This should be fixed. Use the same lying models as corpses for about everything."

Cause (read in main ed06893ce5): `ContainerView.STAND_INS["corpse"]` is one fixed piece, `corpse_lying_human`, for every corpse line; `RoomOccupants._corpses` keeps a dead figure's name, title, place and yaw, but not its body.

## Acceptance

- A mob or player killed in sight lies on in its own dead body as its corpse: no swap when the ground listing arrives.
- Leaving the room and coming back shows the same body, in the same place and direction.
- A corpse nobody saw die gets the body its living creature would have here, lying dead, chosen by the name in the corpse line through the same chooser as the living.
- A creature without a death clip or rig lies on its side, as the living one falls today.
- The human stand-in is left only where the name tells nothing; a check counts those over the mob database.
- The corpse stays a container: click, loot, butcher, label and ring work as before. No figure of a corpse counts as somebody in the room.

## Validation

quick_gate; the related smoke.

## Decisions and evidence

Filed 2026-12-05 by hand from the Worker request (not a map edit, so not through finds.py accept).

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none
Implemented: nothing
Validation: none
Next action: look at the picture and reproduce
Blockers / unverified: none

## Carried over from FEAT.270 (2026-12-21)

The user, 2026-11-13: "fresh corpses should be just simply 'dead' models of the actually killed mobs or players. We have the death animation." Acceptance: a mob killed in sight lies on in its death pose as its corpse; no swap to a generic shape when the corpse line arrives; players too.

## Independent review 2026-12-28 · 6aa9cc258063 · corpse-review

- reviewer: corpse-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 6aa9cc258063
- verdict: land
- check: containers_smoke
- source: <storage>/readings/hardening-five-1227/review-513.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
