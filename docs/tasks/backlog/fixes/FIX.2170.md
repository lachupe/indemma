---
id: "FIX.2170"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "The acceptance bullets hold in the named test and count"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2273-2170-hill-cavekit-1229"
worktree: "mume3d-bf-2273"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2273", "branch": "fix/2273-2170-hill-cavekit-1229", "started": "2026-12-29T09:47:26Z"}
---

# FIX.2170 — Cave kit walls and gates in the cave's rock are darker than the cave around them
## Goal and scope

Request: seen by the lead and the worker in the pictures of FIX.1911 (flat half wall beside a gate) on 28 Dec 2026, not reported by a player.
Outcome: a cave kit piece that wears the cave's rock is about as bright as the cave shell beside it.
Constraints: the pieces take the colour formula of the hewn kits (the piece's own mean colour times the rock colour), which darkens twice; the hewn kits themselves must not change without a look.

## Acceptance

- At 34382 south (strip right of the door) and 8137 west (panel round the arch) the piece and the shell beside it match in brightness, by numbers from the same picture and by eye.

## Validation

Checks: side_one_drawer_smoke stays green; pictures of 34382 south and 8137 west before and after.

## Decisions and evidence

Pictures: storage/bugfixing-ten-1228/1911-pics (laptop), files s34382-after.png and w8137-after.png.

## Handoff / resume

Updated: 2026-12-28 (CET)
Implemented: nothing
Next action: measure both colours at 34382 south
