---
id: "FIX.2163"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The column's lines have the icons' colour and stand clear of the buttons"}
topic_plan: "self"
fast_check: "hud_lower_right_smoke"
deep_check: "landing gate and a picture"
---

# FIX.2163 — The lines between the sections of the vertical button column are hardly visible
## Goal and scope

Request: "Can we add separators to the vertical tool buttons too?" (the user, 2026-12-28, after FIX.2128)
Outcome: the column's two faint lines become the bottom row's bright ones. Sections and order stay: Track, Locate, Scout |
Quests, Achievements, News, Maps, Weather | Who, Where, Whois, Comms.

## Acceptance

- The two lines between the column's three sections have the icons' colour and clear room above and below.
- Every button keeps its size, order and section; the column still ends over the bottom row.

## Validation

- `hud_lower_right_smoke`, and a picture of the right side at 1920x1080.
