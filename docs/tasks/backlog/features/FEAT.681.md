---
id: "FEAT.681"
kind: "feature"
status: "open"
priority: "P3"
area: "gameplay/group"
renamed_from: []
owner: "unassigned"
verification: {"test": "indemma-libs TestFollowers and TestFrontend frames read each group sentence; follow_protect_smoke shows leader_id taking groupLeader first"}
topic_plan: "self"
fast_check: "tests/follow_protect_smoke.gd"
deep_check: "ctest in indemma-libs"
implementers: ["0de121d9-d16e-46da-8f0c-a10920a0c98e"]
stage: "gate"
branch: "feat/681-677-group-leader-after-effects-1219@4019771903"
assignment: {"session": "0de121d9-d16e-46da-8f0c-a10920a0c98e", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T18:23:33Z"}
---

# FEAT.681 — Group leader from MUME's group sentences: MMapper reads 'You are now a member of X's group.' and the leadership transfer lines
## Goal and scope

Request: split from FEAT.482 (the user, 2026-12-03: "gmcp group support, grouping support in general"), its third
point: "The leader is known from MUME's words, not guessed from list order."
Outcome: FEAT.482's first slice (2026-12-19) gates the group menu's leader entries on `GroupState.leader_id()`,
which knows the leader from MMapper's follow bonds (`MMapper.Char.Followers` `leader`: whom the player follows, or
the player when followed) and GMCP's own flag, never from the list's order. A follow chain (the player follows X who
follows the real leader) or a transfer without a follow change still gives the wrong leader. MUME says it in its
group sentences (counted in keep/mume-logs 2026-12-19): "You are now a member of Zalasta's group.", "Ugúlukk (ugu)'s
group" with the label, "X transfers group leadership to you.", "You transfer group leadership to Tollin.", "You are
no longer a member of the group!", "X disbands his group.", "You leave the group.". MMapper reads these into the same
package (a field such as `group_leader` beside `leader`), and `leader_id()` takes it first.
Depends on: FEAT.482 (landed first slice).
Constraints: AGENTS.md "a new kind of data from MMapper is wired end to end in the same change"; MMapper `mume3d`
instructions; spec section "MMapper.Char.Followers".

Fact and owner: group.leader, owner src/runtime/session/group_state.gd:leader_id.

## Acceptance

- After "You are now a member of X's group." the group menu treats X as the leader, even when the player follows
  someone else; after "X transfers group leadership to you." the player leads; after a disband or leave nobody does.
- MMapper TestFrontend cases for each line, a golden frame, the spec table updated.

## Validation

MMapper TestFrontend; tests/group_manage_smoke.gd extended with the new field; quick_gate.

## Decisions and evidence

- MUME help group (https://mume.org/help/group, fetched 2026-12-19): "The group leader is always listed first."
  GMCP's list order is not verified to be that order, so it is not used.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: none
Implemented: none
Validation: none
Next action: MMapper CharFollowers.cpp: read the group sentences into a `group_leader` field
Blockers / unverified: the wording of MUME's answer to `group X remove` (none in the logs)
