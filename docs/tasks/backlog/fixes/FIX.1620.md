---
id: "FIX.1620"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "the solved land on the way from 8746 to 8747 stays between the two floors, give or take a step"}
topic_plan: "self"
fast_check: "a test of the named cause"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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

## Cause and class 2026-12-24

Findings with the top 20: <storage>/topics/bugfixing-1223/b6-1620-findings.md. The hump is natural hill land in the one-cell gap between 8746 and 8743 that no room claims; the way to 8747 (which lies north-west for an exit east) starts at its foot. Land is held only for touching rooms or straight gaps up to one cell (bake/edges/doorways.py), and the corridors join rect to rect, not along the walked line. It is a class: of 799 one-sided ways 83 have land more than a step above both floors, 37 more than 5, 16 more than 8; worst 7734 south to 7748 (17.2), 7757 east to 7754 (16.2), 8312 west to 8332 (14.1). Neither the next bake nor FIX.976 changes it (by the diff). Lead's recommendation: one rule that holds the land along the walked line of every such way, except where the rooms' words tell of a climb, with the 83 ways listed before and after; it needs a land bake. Not started: more than 30 places change, so the user decides.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: needs a user decision. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
