---
id: "FEAT.273"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.273 — The bake lays the up/down raise of hill room pairs

## Goal and scope

Some hill rooms are joined by an up/down exit, and the game raises the upper room itself when it draws. The user (2026-11-12): "The
rooms actually look correct. Bake doing heights sounds ok though." So the bake should give these pairs their heights, and the game's raise
goes away. The result must look the same: the same floors, the same gentle steps, no new cliffs. Low priority, after the ridges
(FEAT.227).

## Done when

- The bake's heights put each up/down hill pair at the floors the game shows today.
- The game's own raise for these pairs is deleted.
- A captured pair looks the same before and after.

Origin: FEAT.226, the members that take no lift (raised up/down pairs).
