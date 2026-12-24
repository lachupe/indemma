---
id: "FIX.1620"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"measurement": "the solved land on the way from 8746 to 8747 stays between the two floors, give or take a step"}
topic_plan: "self"
fast_check: "a test of the named cause"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing"]
stage: "in-progress"
branch: "fix/1620-hump-8746-1224"
worktree: "mume3d-bf-1620"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1620", "branch": "fix/1620-hump-8746-1224", "started": "2026-12-24T10:05:49Z"}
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
