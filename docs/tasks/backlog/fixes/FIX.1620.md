---
id: "FIX.1620"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "The land on the way 8746 to 8747 no longer rises above both rooms, now 124.2 between floors of 113.4 and 116.5"}
topic_plan: "self"
fast_check: "Read the solved land along the way from 8746 to 8747 and name what raises it"
deep_check: "After the bake the land along the way stays between the two rooms' floors, give or take a step"
---

# FIX.1620 — A hump of land stands across the way from 8746 east to 8747

## Goal and scope

8746 leads east to 8747. The floors are 113.4 and 116.5, but the land between them rises to 124.2 and then falls 8.4 m in about 2 m. No text
names a hill. Find what raises the land there and repair that cause.

## Acceptance

- The land on the way from 8746 to 8747 stays between the two floors, give or take a step.
- No other way beside it gets a new step.

## Validation

The solved land read along the way before and after; the named cause covered by a test.

## Decisions and evidence

- Measured by the review of FIX.976 on the release land of 2026-12-23; not drawn, and the cause is unknown.
- Both rooms say "You are amidst a circle of trees".
- 8747 is placed north-west of 8746 although the exit is east, so the way may cross land that belongs to neither room.
- The footprint beside it, smelly-cave-2, has the level 115.8 and is not the hump.
