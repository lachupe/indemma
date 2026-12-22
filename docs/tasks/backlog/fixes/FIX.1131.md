---
id: "FIX.1131"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "small"
landed: "516e10dfbc3d 2026-12-22"
landed_work: "4fbc762fd7e1"
stage: "live"
stage_note: "Missing to close: an independent review; camera unclear: the text of FIX.1131 names request 5cc8a92d469a6fcc388b220857616197; say whose request it is with task_index.py set FIX.1131 --request=ID, or --drop-request=ID --note=WHY where it is only quoted; a named check (a test_*.py or *_smoke that proves it)"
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
