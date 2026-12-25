---
id: "FEAT.482"
kind: "feature"
status: "done"
priority: "P2"
area: "gameplay/group"
renamed_from: []
owner: "unassigned"
landed: "4a88bf687272 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.482 — Group management: a group button on a player who starts following, and remove, leave, disband and transfer leadership
## Goal and scope

The user, 2026-12-03 (exact words, the whole request):
> Launch an agent to dig up, check and implement:
> * gmcp group support, grouping support in general (X raises hand -> group him via showing gup button or quick action)
> * someone says and tells "resc" or 'rescue" -> button, or quick action to try "rescue X"
> * news reader, board reader, help files reader -> all about the same, long texts with pager. Plus some interface to select what to read, examine the board or news files. There are a few boards, news and justice at least.
> * May be a filtered reader for communications, with short timestampt.
> * timestampt on keypress in transcript and log
>
> Read the whole mume docs, see if i am missing something!
> Check all commands and what the user can do!

The study behind this ticket: `<storage>/mume-docs-audit/` (COMMANDS.md, GMCP.md, GAPS.md), from MUME's help pages
fetched 2026-12-03 (https://mume.org/help/<topic>, pages generated 2026-11-30) and the community logs in
`keep/mume-logs/elvenrunes`.

This ticket is the first bullet: "gmcp group support, grouping support in general (X raises hand -> group him via
showing gup button or quick action)".

What exists (checked on main 908f02a6e):
- GMCP Group.* is read whole (src/runtime/session/group_state.gd): every field MUME sends (help gmcp group: id,
  name, label, type, position, room, mapid, ride, blind, bashed, waiting, poison, slept, wound, snared, hungry,
  thirsty, sanctuary, hp/mana/mp and their words). The frames (src/runtime/hud/group_frames.gd) show it, with
  danger, "fled east", leads/following/protects, and a right-click menu with Follow / Protect.
- "X raises his hand." → a "group" button beside X (FEAT.42; MMapper `MMapper.Room.HandRaised`, parser
  src/parser/CharFollowers.cpp). Built on both mains; FEAT.42 waits only for its live look. Not duplicated here.
- The group tell (G, gtell button), Assist, Save, Calls.

Missing (MUME's help group, https://mume.org/help/group):
1. "X starts following you." (50 hits in the community logs; the line Powwow's old auto-group action fired on, help
   secure_actions) → the same small "group" button beside X as the raised hand, click only. MUME's group of a
   follower is the usual way to build a group: the leader is followed, then groups.
2. Frame menu entries, player members only, leader-only where MUME says so: "Remove from group" (`group <name>`,
   or `group <name> remove` when not in the room), "Make leader" (`group <name> transfer`), and on the player's own
   frame "Leave group" (`group me`) and, for the leader, "Disband group" (`group <own name>`, asks first).
3. Who leads: GMCP Group has no leader field ("The first member of the list is the head of the group", help group;
   target_bar.gd guesses). MUME says it in words: "You are now a member of Gritty (MAT)'s group." (32 hits),
   "You transfer group leadership to Tollin." Read those (MMapper) into the leader, so the menu knows who may
   remove and transfer.
4. GMCP's group letter "g" (glowing) has no GMCP field; nothing to do.

Rule check (https://mume.org/rules/actions, fetched 2026-12-03): grouping is not a fight action; a button shown on a
line and pressed by the player is fine. Never group by itself (rules robots).

Fact and owner: the leader of the group, owned by GroupState (group_state.gd); `tools/facts.py who group` before
coding; new row "group.leader" if none.

MMapper must change: yes, small. Read "X starts following you." into an event like HandRaised (or extend
`MMapper.Char.Followers`, spec "MMapper.Char.Followers", which may already carry it: check first) and read "You
are now a member of X's group." / "You transfer group leadership to X." into the leader (a field on the followers
package or a new `MMapper.Group.Leader {name}`). The client half (menus, button) needs no MMapper.

Files an implementer touches: src/runtime/hud/group_asks.gd (the follow button beside the raised-hand one),
src/runtime/hud/group_frames.gd (menu entries), src/runtime/session/group_state.gd (leader),
src/runtime/session/followers_state.gd (offers), the spec section, tests/group_asks_smoke.gd and a group_frames
smoke; MMapper src/parser/CharFollowers.cpp, TestFrontend, a golden frame.

## Acceptance

- A player who starts following the character gets a small "group" button beside the figure; a click sends
  `group <keyword>`; nothing is sent by itself.
- A member's frame menu offers Remove and Make leader to the leader; the player's own frame offers Leave, and
  Disband (asked first) to the leader. Each sends MUME's own command once and waits for the Group.* change.
- The leader is known from MUME's words, not guessed from list order.

## Validation

group_asks and group_frames smokes (synthetic Group.* and follow lines), MMapper TestFrontend cases for the follow
and leader lines, quick_gate; the user's live look with a real group.

## Decisions and evidence

- Lines from keep/mume-logs/elvenrunes (counted 2026-12-03): "X starts following you." 50, "X stops following you."
  45, "You are now a member of Y's group." 32, "X has left the group" 10, "You leave the group" 4, "You transfer
  group leadership to X." 7.
- Related: FEAT.42 (raised hand, built), FEAT.395 (heard calls as a shipped action).

## Answer 2026-12-03 (Fable's question)

Display of the group (who shows how) is the group manager window, FEAT.492 (the user, 2026-12-03).

## Built 2026-12-19 (first slice, branch claude/feat-482-42-group-59cef5)

- No MMapper change: `MMapper.Char.Followers` already carries `players` ("X starts following you." / "X now follows
  you."). GroupAsks gives a player newly in `players`, not grouped, the same "group" button beside the figure as a
  raised hand; it goes when they stop following, join, are clicked, or after 90 s. Only the click sends `group <Name>`.
- Group menu (GroupState.group_offers(), GroupFrames): a player member's frame offers Remove from group
  (`group <word> remove`, which MUME takes in and out of the room, so `group <word>`'s add/remove toggle is never
  relied on) and Make leader (`group <word> transfer`); the player's own frame offers Leave group (`group me`) and
  Disband group (`group <own word>`, a confirmation first). Shown only while another player is in the group.
  Each sends once and waits five seconds or until the group's members or leader change (entry disabled meanwhile).
- Leader rule (decided here, worker): leader entries show while the player leads or nobody is known to lead; they
  hide when someone else is known to (MMapper's follow `leader`, GMCP's flag). Leave hides while the player leads.
  Never from the list's order. MUME refuses a command the player may not give, as with the raised-hand button
  (Fable 2026-11-12).
- Split off: FEAT.681, the leader from MUME's group sentences ("You are now a member of X's group.", the transfer
  lines), an MMapper reader; it fixes follow chains and transfers.
- Facts: new rows group.leader (GroupState.leader_id) and group.commands (GroupState.group_offers).
- Tests: tests/group_manage_smoke.gd (new), group_asks_smoke (follow button), follow_protect_smoke (menu labels).

## Handoff / resume

Updated: 2026-12-19 CET
Commit: branch claude/feat-482-42-group-59cef5
Implemented: follow button, Remove / Make leader / Leave / Disband entries
Validation: group_asks_smoke and follow_protect_smoke passed on the test machine; group_manage_smoke see the gate
Next action: coordinator lands; then the user's live look with a real group
Blockers / unverified: the look in play; MUME's exact answers to remove, leave and disband (not in the logs)

## Audit 2026-12-20

Moved from stale `baking` (`nobake1219zi`, no package running) to `gate`.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
