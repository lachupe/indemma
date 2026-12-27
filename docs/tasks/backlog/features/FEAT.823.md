---
id: "FEAT.823"
kind: "feature"
status: "open"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "Who and where list"
requests: ["1780b231a8dc6b1b7a708b9ff494f67b"]
verification: {"scenario": "A click on a named player offers Whois and the answer shows in the info window"}
topic_plan: "self"
fast_check: "thing_card_smoke, info_window_smoke"
deep_check: "landing gate"
implementers: ["Who and where list", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "in-progress"
branch: "feat/who-where-tell-1227"
worktree: "mume3d-who-where"
assignment: {"session": "a8358f32-4336-57b9-99e6-a54794557bfe", "name": "Who and where list", "machine": "archalpha", "worktree": "mume3d-who-where", "branch": "feat/who-where-tell-1227", "started": "2026-12-27T12:41:49Z"}
---

# FEAT.823 — Click on a person: Whois, beside Follow, Group and Tell
## Goal and scope

Request (the user, in game, 2026-12-27): "click on a char needs a whois action, follow action, group action etc"
Outcome: the menu of a clicked player offers Whois; Follow and Group are there already.

## Acceptance

- Clicking a player offers Whois, Follow (or Unfollow), Group and Tell; Whois sends `whois NAME` and its answer is shown in the Who window.
- A creature gets no Whois.

## Validation

tests/info_window_smoke.gd and the thing card smokes.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/1780b231a8dc6b1b7a708b9ff494f67b.webp`. Part 5 of FEAT.812, done here on `feat/who-where-tell-1227`; Abandon stays with FEAT.812. Nod and Follow for creatures are on `claude/feat-people-menu-1545-1547-1555-1556-caf994`.

Session log, 2026-12-27 (Live session bugs): In the log: sent at 13:08:21 from Home of the Grey, where the position was lost (FIX.2063); the room on its picture is therefore the room before. Log: `<storage>/perf/live-1227-position/all-2026-12-27-125105.log` (both machines).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
