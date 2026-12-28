---
id: "FIX.2216"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"scenario": "Inspect stairs in Rivendell from both ends and compare Blue Mountains"}
topic_plan: "self"
fast_check: "kit_stair_smoke"
deep_check: "elven_lids_map_smoke and game views"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "in-progress"
branch: "integration/elven-stairs-28"
worktree: "mume3d-elven-stairs-28"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-elven-stairs-28", "branch": "integration/elven-stairs-28", "started": "2026-12-28T18:50:11Z"}
---

# FIX.2216 — Give important Elven stairs continuous ornament and readable landings from both directions
## Goal and scope

Request:
> I think what does not fit well still are the stairs and exits up/down in general. For rivendell, they look very off.
>
> Even dwarven stairs in blue mountain often look off.
>
> We ned to consider, how to connect important up/downs with true elvish stairs, with lits of decor and detail

## Acceptance
* Give maintained elven stone flights detailed balustrades, keeping the route legible from both ends.
* Check Rivendell open and private stairs and Blue Mountain examples. Keep authored routes, gates, special stair models and rustic paths intact.

## Validation
Stair mesh smoke tests, map smoke and in-game views.

## Decisions and evidence
ADR 0330 materials, 0548 elven look. Room 8060 explicitly names ornate stairs.

## Handoff / resume
In progress, evidence in storage/topics/elven-stairs-28.
