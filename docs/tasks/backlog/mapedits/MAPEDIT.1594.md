---
id: "MAPEDIT.1594"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Check which rooms connect. Stagger the eastern platforms uphill, seat exposed ledges on supports and correct the west and vertical approaches without changing the graph."}
topic_plan: "self"
fast_check: "way_placement_smoke"
deep_check: "Inspect both approaches after bake"
---

# MAPEDIT.1594 — Step the eastern Bruinen platforms uphill and support the ledges

## Goal and scope

House kit chat, 29 December 2026. “Fix the bridge above, fix the old wall use, fix missing buildings on some lanes and continuity of the long rooms, and placement of the connected rooms on long rooms sides.” “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Check which rooms connect. Stagger the eastern platforms uphill, seat exposed ledges on supports and correct the west and vertical approaches without changing the graph.

## Acceptance

- Check which rooms connect. Stagger the eastern platforms uphill, seat exposed ledges on supports and correct the west and vertical approaches without changing the graph.

## Validation

Capture rooms: 8028, 18145, 8020
Run way_placement_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> this part lacks support below
> this exit up/down still does not work well
> west here is also broken
> this "platform" also has to climb E N and then more E N as we did with the souther platforms

## Handoff / resume

Initial implementation on fix/rv-platform-29.
