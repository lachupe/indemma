---
id: "MAPEDIT.1838"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House Kit New"
verification: {"visual": "Inspect each target in the acceptance table for correct silhouette, finish and clear approaches."}
topic_plan: "self"
fast_check: "Compare room-specific bounds, opening clearance, ways and dressing with baseline."
deep_check: "Check both cameras from each approach on matching shared world after review."
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "handed-over"
branch: "mapedit/1839-sewer-stonework-0101b"
worktree: "mume3d-hk-sewer2"
stage_note: "Models, room lines and tests are written. Not seen in the game: needs one Godot import, the landing gate, the shared bake and pictures of 11695, 11720 and 11721."
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-sewer2", "branch": "mapedit/1839-sewer-stonework-0101b", "started": "2026-12-31T17:50:19Z"}
---

# MAPEDIT.1838 — Tharbad sewers — water chute and collapsed tunnel ends

## Request

User “What about the rest of the sewer fixes from the API study? Give House Kit New tasks to work on in parallel with High Worker.” “Focus on the walls, shapes, water and all the sewer specialties and details.” “Use the house kit worker sessions for all implementations. Give it full and strict execution plans, review its work. You are the architect!”

## Acceptance
- Show a descending swirl in 11695 and preserve the one-way drop.
- Hide the intact backing of each collapse from the approach and retain the clear return.

House Kit New owns only these cells. Recheck the study against landed main a293b5b009 or successor and its matching world first. Retain anything already correct. No changes to room positions, exits, triggers, secrets, collisions, routes or gameplay. Use supported House Kit assets or local details, no new use of retired wall kits or their code. No global rule changes.

|Cell|Study baseline|Target|
|---|---|---|
|11695|Smooth brick around a plain drop|Keep the opening and exact one-way transfer to 11696. Form a broken jagged stone lip with water visibly curling down the inside of the throat. Place a few torn scraps on peripheral rocks. Keep the centre clear. No flat puddle substitute.|
|11720|Small rubble in front of intact east wall|Build a convincing east blockage with broken beams, earth and stone. Conceal intact backing to roof. Keep blood at the foot of the pile and west return clear.|
|11721|Scattered stones in front of intact west wall|Close the west view with large fractured rock blocks and a stone soffit. Water is heard beyond, keep visible floor dry. Preserve east return.|

## Validation

Compare every listed cell and adjoining approach before and after. Keep collapse props within 3 m of blocked ends and fixtures outside movement lanes. Check clearance with a group, both cameras, discovery states, overhead and lower floors. No marks indicating concealed ways. Return precise owned rows, inverse, measurements, tests and commit for architect review. Record any unmet target explicitly. No standalone bake. Verify on the next matching shared bake.
Capture rooms: 11695, 11720, 11721
