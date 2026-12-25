---
id: "FEAT.681"
kind: "feature"
status: "done"
priority: "P3"
area: "gameplay/group"
renamed_from: []
owner: "unassigned"
verification: {"test": "indemma-libs TestFollowers and TestFrontend frames read each group sentence; follow_protect_smoke shows leader_id taking groupLeader first"}
topic_plan: "self"
fast_check: "tests/follow_protect_smoke.gd"
deep_check: "ctest in indemma-libs"
implementers: ["0de121d9-d16e-46da-8f0c-a10920a0c98e", "60a59fa4-9e14-4e7b-9232-08bcdf18b42f"]
landed: "401977190360 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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
Commit: Indemma feat/681-677-group-leader-after-effects-1219 4019771903; libs 9bb2206
Implemented: CharFollowersTracker reads the group sentences into MMapper.Char.Followers `groupLeader` {grouped, name, you}; FollowersState decodes it; GroupState.leader_id() takes it first (nobody after leave/disband).
Validation: TestFollowers groupLeaderTest and line table, TestFrontend Char.Followers frames, TestMumeCore end to end; follow_protect_smoke; quick_gate --landing passed (4 of 4, 131 python modules).
Next action: coordinator lands libs, MMapper and Indemma together (the client tolerates a package without groupLeader).
Blockers / unverified: no live capture; MUME's answer to `group X remove` still unknown (not read). The group.leader facts row is on FEAT.482's branch; its `sees` should name groupLeader first.
indemma-libs: https://github.com/lachupe/indemma-libs.git feat/681-679-677-mmapper-1219 9bb2206 (32/32 ctest, clang-format clean)
MMapper: https://github.com/lachupe/MMapper.git feat/681-679-677-libs-1219 873286ac
MMapper notes: submodule at 9bb2206; 24/24 ctest

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
