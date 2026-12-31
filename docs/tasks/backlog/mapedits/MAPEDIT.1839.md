---
id: "MAPEDIT.1839"
kind: "mapedit"
status: "open"
priority: "P2"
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
stage_note: "Built at 2a5b69324f, not seen in the game. Holds the four rooms and the review fixes of MAPEDIT.1838. Unmet: the lower walls of 93833 stay plain, kept clear of the doors; overhead camera has 0.60 m of 0.7 m at the far corner of the trapdoor in 102444. No gate, Godot run or bake done."
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-sewer2", "branch": "mapedit/1839-sewer-stonework-0101b", "started": "2026-12-31T17:50:23Z"}
---

# MAPEDIT.1839 — Tharbad sewers — round chamber, vaulted nook and corridor stonework

## Request

User “What about the rest of the sewer fixes from the API study? Give House Kit New tasks to work on in parallel with High Worker.” “Focus on the walls, shapes, water and all the sewer specialties and details.” “Use the house kit worker sessions for all implementations. Give it full and strict execution plans, review its work. You are the architect!”

## Acceptance
- Show a continuous curved chamber and a vaulted nook with accessible openings.
- Keep corridor brackets empty in 93648 and show mica stone in 93833 without obscuring doors.

House Kit New owns only these cells. Recheck the study against landed main a293b5b009 or successor and its matching world first. Retain anything already correct. No changes to room positions, exits, triggers, secrets, collisions, routes or gameplay. Use supported House Kit assets or local details, no new use of retired wall kits or their code. No global rule changes.

|Cell|Study baseline|Target|
|---|---|---|
|95746|Square ashlar chamber with two arches|Continuous smooth round inner wall, flat stone ceiling about 7.6 m above flagstones. Reuse existing square opening and both arches. Partly board the small south arch without blocking travel. Keep east approach clear.|
|102444|Large square nook with plank floor|Curved ceiling sweeping low round perimeter, standing space at centre. Preserve boards and offset trapdoor. Suggest tight scale visually without squeezing collision, hiding party members or clipping camera.|
|93648|Straight corridor with wooden side doors|Place 3–4 paired empty iron brackets on east and west clear of doors. Sparse ceiling beads concentrated east. Preserve level passage, no new flames.|
|93833|Plain stone and existing torch by metal doors|Broad smooth grey slabs on walls, floor and ceiling, subtle mica flecks. High iron torch brackets on each feasible wall, count existing fixtures once, preserve light budget, black doors and all existing way states. No new hole.|

## Validation

Compare every listed cell and adjoining approach before and after. Keep collapse props within 3 m of blocked ends and fixtures outside movement lanes. Check clearance with a group, both cameras, discovery states, overhead and lower floors. No marks indicating concealed ways. Return precise owned rows, inverse, measurements, tests and commit for architect review. Record any unmet target explicitly. No standalone bake. Verify on the next matching shared bake.
Capture rooms: 95746, 102444, 93648, 93833

## Note 2026-12-31

Waits on model: prop:tharbad-empty-torch-socket Meshy replacement for the procedural socket in 93648. Use existing textured occupied sconce in 93833 if it fits. Check finish and alignment in both cameras. Follow-up only, do not reopen shared bake.
