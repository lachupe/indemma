---
id: "FIX.1131"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "small"
requests: ["3f3244a9666dbebf1603efff0a3513cf"]
implementers: ["4e7c202e-c3e2-4c76-894c-5ab01f42c2c0", "Fix 1537 and 1131 white ball, drips", "Laptop Stabilization"]
landed: "9a1a57c08b3a 2026-12-24"
landed_work: "9a1a57c08b3a"
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "opus", "day": "2026-12-23", "sha": "9a1a57c08b", "verdict": "land", "check": ["test_trickling_not_ceiling_drips.py"], "source": "subagent report 2026-12-23, session Fix 1537 and 1131 white ball, drips", "topic": {}, "recorded_by": "unregistered", "landed": "9a1a57c08b3a 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1131 — Outdoor rooms with trickling water render ceiling drips from above
## Goal and scope

The user, 2026-12-13, from their install `86c4c606` (local build, request `5cc8a92d469a6fcc388b220857616197`, Trail along the Stream `108`), verbatim:
"the desc says, the water trickles from many tiny gullies. But the game renders water dripping from above, as raid or cave ceiling."

In `data/vocab/ground_families.json:238-242`, `"particles.words.drips"` includes `"trickl"` alongside `"drip"` and `"drop"`, causing outdoor rooms whose description mentions water trickling along the ground/gullies (such as Trail along the Stream `108`, an open sunlit hillside trail) to spawn falling ceiling-drip particles from mid-air above the player as if indoors in a cave or in rain. Ceiling `drips` particles should only trigger for actual overhead dripping in roofed/cave/indoor contexts (not ground-level trickling in open-sky outdoor rooms).

Picture: `<keep>/finds/request-pictures/5cc8a92d469a6fcc388b220857616197.webp`

Fact and owner: not looked up (`tools/facts.py who drips`, `who particles`)

## Acceptance

- Open-sky outdoor rooms describing ground-level trickling water (including Trail along the Stream `108`) do not render falling ceiling-drip particles from above.
- Caves and roofed wet interiors that genuinely describe overhead dripping keep their ceiling drips.

## Validation

`tools/quick_gate.sh` plus targeted particle/room-reading tests and a visual check in Trail along the Stream (`108`).

Named checks: a new test: test_trickling_not_ceiling_drips.py (to be written by the fix: an open-sky outdoor room describing trickling water gets no ceiling-drip particles, and a cave describing overhead dripping keeps them).

## Decisions and evidence

- 2026-12-13, UX & UI track (Neon): filed from the user's Cloudflare Worker request `5cc8a92d469a6fcc388b220857616197` (arrived `2026-12-13T01:10:02Z`, install `86c4c606`).

## Handoff / resume

Updated: 2026-12-13 CET (Neon, UX & UI track)
Commit: branch `chore/ux-intake-1213` (intake filing only)
Implemented: ticket filed and request picture saved to `<keep>/finds/request-pictures/5cc8a92d469a6fcc388b220857616197.webp`.
Validation: `tools/task_index.py check`
Next action: inspect all callers of `ground_families.json` `particles.words.drips` and runtime drip-particle emitters, remove `"trickl"` from overhead drips (and gate overhead drips to roofed/cave rooms), and verify in room `108`.
Blockers / unverified: none

## Capture

Capture rooms: 108
Look from the south at the stream.

## Note 2026-12-21

2026-12-21 branch fix/1131-ground-trickle-1221 @ b9329ae2b2 pushed. Ran: test_trickling_not_ceiling_drips, test_readings_ground, test_room_record (OK). Waits for Godot: capture of room 108 (no falling drops, trickle sound kept). Bake owed: readings_ground.json input only.

## Verification 2026-12-22: failed

The landing 89cca6448a11 names it in a `Fixes:` trailer, but its rooms (108) printed the same before and after the package (tools/room_changes.py show FIX.1131): an unchanged room cannot pass, so it is open again.

## Covers, player report 2026-12-22

The user in play, 2026-12-22, version 0.3.0, at Trail along the Stream (108), verbatim: "This water dripping happens in this room ALL the time. It is obviously misreading something about the stream, which is absent"

| Request | Room | Words | Picture |
| --- | --- | --- | --- |
| 3f3244a9666dbebf1603efff0a3513cf | 108 | This water dripping happens in this room ALL the time. It is obviously misreading something about the stream, which is absent | <keep>/finds/request-pictures/3f3244a9666dbebf1603efff0a3513cf.webp |

## Note 2026-12-23

2026-12-23: 108 draws no drips on origin/main: its row in data/overlays/readings_ground.json has no family since 718f287b92, which is in v0.3.1 and not in v0.3.0, the version of the second report. The before/after print does not cover room particles as far as checked here. Left over: under a roof or rock, water that only trickles over the floor or down a wall still dripped, by the words path of tools/readings_ground.py and the vocabulary's trickl. fix/1131-outdoor-drips-1223 draws drips only from words about water from overhead: 130 rooms stop, none start. Needs a bake.

## Independent review 2026-12-23 · 9a1a57c08b3a · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-23
- sha: 9a1a57c08b3a
- verdict: land
- check: test_trickling_not_ceiling_drips.py
- source: subagent report 2026-12-23, session Fix 1537 and 1131 white ball, drips
- recorded_by: 4e7c202e-c3e2-4c76-894c-5ab01f42c2c0

## Why 108 printed the same 2026-12-23

The first fix did take effect at 108. Read from the baked data/world/overlay.var of the 0.3.1 bake (2026-12-22 20:24): 108's particles row has no family and says 'not drawn: nothing is overhead under the open sky'; place_particles.gd draws only rows with a family. In v0.3.0 the row had family drips, and the second report came from 0.3.0. The print was equal because tools/room_fingerprint.gd builds the room, its props and entrances but never PlaceParticles, so no change of drips can show in it: it cannot judge this ticket, and would call 108 unchanged after the next landing too. What differs now: the first fix asked only whether something is overhead; fix/1131-outdoor-drips-1223 also asks whether the words say water comes from overhead, so 108 is no drips by its words as well, and 136 roofed or underground rooms with mere trickles stop dripping. The check is test_trickling_not_ceiling_drips.py. Not looked at in the running game.

## Note 2026-12-23

The reopening of 2026-12-22 was wrong, and so was this session's word that it was correct: the room print does not hold particles, so 'printed the same' said nothing about the drips. 718f287b92 took the family off 108's row and 108 draws no drips since v0.3.1. FIX.1583 makes the print hold what the air draws. State and branch stay with the session that has this ticket.

## Independent review 2026-12-23 · 9a1a57c08b · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-23
- sha: 9a1a57c08b
- verdict: land
- check: test_trickling_not_ceiling_drips.py
- source: subagent report 2026-12-23, session Fix 1537 and 1131 white ball, drips
- recorded_by: unregistered

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
