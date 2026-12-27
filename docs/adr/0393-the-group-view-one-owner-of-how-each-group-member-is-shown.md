# 0393 — The group view: one owner of how each group member is shown
Status: accepted, revised in part by 0569
Date: 2026-12-16   Decided by: the user (2026-12-03, 2026-12-09, 2026-12-10); Fable for the open details (2026-12-03, 2026-12-08)
Tags: hud, ui, settings   Tickets: FEAT.492

## Evidence
The user, 2026-12-03: "for the group we need a manager dialog window, where you can select who is shown and not. You
can setup how many may be shown as big avatar plus notification bar (core group) Who will be shown as little hp, mana
bars Who eill not be shown. And how much to show max. New joiners are checked against max capacity. User can set up
capacity, scale and setup whete each card appears. All in this one dialog." and "Settings are permanent for the user,
stored".

The user, 2026-12-09: "show may be up to 4 more people in a very small version and the rest may be as simple minimal 3
lines hp, mana, moves", "a small button or config option to hide directly when one appears on the screen", "May be add
an option to work the other way around - new member HAVE to be enabled to appear on the screen" and "Not only on the
screen, on minimap, on main view etc as grup members".

The user, 2026-12-10, on who must switch the group data on: "I am not sure if people can disable it in game or the
player has to enable it somehow too." MUME's help says the group's state is "automatically shared": nothing to enable.

## Context
GroupFrames chose the look of the group by its size (full frames up to 3, compact up to 5, a list past that, or cards
and a roster across the top) with pinned, auto or hidden per member by right-click, kept in the profile's
`group_frames` field. The choice of who is shown lived in the frames only: the minimap and the world's group marks
showed everyone.

## Decision
- `GroupView` (`src/runtime/session/group_view.gd`) owns how each player of the group is shown (`group.shown_as`):
  core, small, hidden, waiting or no place. `arrange()` is a pure function of the group's players in the group's
  order, the stored settings and what fits on screen: hidden members out; hand choices first in their stored order,
  then automatic members in the group's order; core takes from that rank until the core places (shipped 4) are full,
  a member stored small never; small bars until most shown (shipped 11); the rest have no place and are counted on a
  "+N" chip. With "New members: Wait until I enable them" a member never chosen waits with no place, on a chip that
  enables them at a click. Leaving the room or dying changes no tier.
- Core is a card with a small avatar, the name and thin hp, mana and moves bars; small is the name and three thin
  lines hp, mana, moves. Card size Small, Normal or Large scales the cards from their design sizes (no transform).
  Stands: Across the top (shipped, the band right of the player's frame and the room card) or Down the side (the same
  place, the cards one under the other).
- A card of a member who joined after the first group list of the session (GroupState.forming) carries a hide button for 8 seconds; the card's right-click
  menu offers Group… and Auto / Core / Small / Hidden.
- Hidden or waiting means the same everywhere: no card, no minimap mark, no group mark on the figure in the world.
  Heard calls, Save's pick and every rule that reads `GroupState` still count them as members.
- The Group window (View › Group…, `#window group` (bindable, no shipped key), the card's and the player's frame's right-click "Group…", the "+N" chip) is the one
  place for all of it: the Group frames switch first, then core places, most shown, card size, stands, new members and
  Reset, then every member under CORE, SMALL, NO PLACE, WAITING and HIDDEN with Auto / Core / Small / Hidden, and the
  stored names not in the group with Forget. Every change shows at once; no Apply.
- Kept per profile, by the member's name, in `profile.json` field `group_view`. The old `group_frames` field is not
  migrated (the user, 2026-12-05: rip out, do not migrate); the first save erases it. Followers (`type` npc) keep their own block outside the
  capacity and the window.
- The window needs no column for "who supports the group manager": every member of the group is in MUME's data.

## Why
The user's words above: one dialog for who is shown and how, stored for good, and a hidden member hidden everywhere.
One owner, so the frames, the window, the minimap and the world's marks cannot disagree.

## Consequences
GroupFrames draws `GroupView.arranged()` only; its size tiers (`FULL_MOST`, `COMPACT_MOST`, `plan()`, `plan_for()`,
`cards_fit()`, the roster), `across` as a field and `profile_group_frames.gd` are deleted, held off by the
`group.shown_as` forbid in `docs/contracts/facts.json`. Open: dragging rows in the window to reorder places (today the
order is the order of the hand choices) and dragging cards freely on the screen (the user, 2026-12-03: "free drag would
be nice too"; not built, places instead, Fable 2026-12-08).

## Sources
FEAT.492; `src/runtime/session/group_view.gd`, `src/runtime/hud/group_frames.gd`, `src/runtime/hud/group_window.gd`;
`tests/group_view_smoke.gd`, `tests/group_frames_smoke.gd`, `tests/group_window_smoke.gd`.
