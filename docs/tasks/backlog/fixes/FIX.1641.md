---
id: "FIX.1641"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No black slit at 105603's opening"}
topic_plan: "self"
fast_check: "a test of the shell mesh's edges"
deep_check: "bake"
---

# FIX.1641 — Dark slits in the rock at the rim of a cave shell's way down (105603)

## Goal and scope

At eye height in 105603 a few small black slits show at the rim of the opening of the way down, between the shell's floor and the
lining. They are gaps in the baked shell (`bake/cave_shell/ways.py`), partly seen before FIX.859; that fix cuts the land that covered
the rest. Up to 24 shell rooms with such an opening may have them.

## Acceptance

- No black slit at the rim of the opening of 105603's way down, at eye height and from above.
- The rim is closed by the rule of the shell, for every room with such an opening.

## Validation

Capture rooms: 105603, 38167, 5614

Focused check: a test of the shell mesh: no open edge between floor and lining at an opening. Needs a bake.

## Decisions and evidence

Pictures: `storage/rented/results/fix-859-staircase-hole-b-1224-1224-120007-921484/pics/` (r105603-waydown, r105603-eyes). Review:
`storage/topics/bugfixing-1223/review-859.md`. The room list: `b6-859-findings.md` in the same folder.
