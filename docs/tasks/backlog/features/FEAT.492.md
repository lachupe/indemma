---
id: "FEAT.492"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "0ac8ff8a3f52 2026-12-16"
asked_user: "2026-12-16 0ac8ff8a3f52 d48bc874491c12cd the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
---

# FEAT.492 — Group manager window: core avatars, small bars, hidden, capacity, scale and where each card stands

## Goal and scope

The user, 2026-12-03 (exact words), answering Fable's question about a large group and a window at 1280x800: "for the group
we need a manager dialog window, where you can select who is shown and not.
You can setup how many may be shown as big avatar plus notification bar (core group)
Who will be shown as little hp, mana bars
Who eill not be shown.
And how much to show max.

New joiners are checked against max capacity.
User can set up capacity, scale and setup whete each card appears.
All in this one dialog."

Today GroupFrames decides the tiers by group size (up to 3 full, 4-5 compact, 6+ list) with pinned / auto / hidden per member
by right-click. One Group window replaces that choice: each member is core (a big avatar with its status row), small (thin HP
and mana bars), or hidden; the number of core places and the most shown are set there; a new joiner takes the first free
place within capacity, else small, else hidden; the cards' scale and where each card stands (the column, or placed) are set
there. Kept per profile (profile_group_frames.gd). The window area (ADR 0235) keeps windows clear of the cards as placed.

## Design (Fable, 2026-12-03)

The user, 2026-12-03 (exact words): "Let fable review and dwsign this one. Settings are permanent for the user, stored".
The whole design, with the review of today's code, the window's layout, the deletions and the slices:
`<storage>/fable-1203-review/GROUP-MANAGER.md`. In short:

- **One owner.** `GroupView` (new, `src/runtime/session/group_view.gd`) owns the settings in play and the decision "how
  is member X shown". Its `arrange()` is a pure function of the group's player members in the group's own order, the
  stored settings and what fits on screen. `GroupFrames`, the Group window and `Hud` only ask it. New registry row
  `group.shown_as` in the same branch.
- **Per member**: core (the card with the big avatar and the status row), small (name, state word, thin HP and mana
  bars), hidden, or nothing stored (automatic). **Capacity**: core places (shipped 3) and most shown (shipped 11),
  each cut to what fits.
- **The rule.** Hidden members out; the rest ranked, hand choices in their stored order, then automatic members in the
  group's order; core takes from the rank until its places are full (a member stored small never), small until most
  shown, the rest have no place and are counted on a "+N" chip. So a joiner takes a free core place, else a small bar,
  else no place; a hand choice is never displaced by an automatic member; when a core member leaves the group the next
  automatic member moves up; out of the room or dead changes no tier and no place.
- **Followers** (NPC) keep their own block after the small bars, outside the capacity and the window.
- **Stored** per profile, by the member's character name (GMCP's ids last one session; MUME gives no account), in
  `profile.json` field `group_view`: `core_places`, `most_shown`, `size`, `stands`, and `members` as an ordered list
  of hand choices (the order is the order of places). Written through `ProfileStore`'s save by
  `profile_group_frames.gd`, which only `GroupView` calls. The old `group_frames` field migrates once (pinned to core,
  hidden to hidden) and is erased. "Someone" is never stored.
- **The window** "Group": size class List, one column. A LAYOUT group (Core places and Most shown as steppers, Card
  size Small / Normal / Large, Stands Across the top / Left column), then the members as `ListRow`s under group
  headings with counts (CORE · 3 of 3 places, SMALL, NO PLACE, HIDDEN, NOT IN THE GROUP folded): Name, State, and
  Shown as with four segments Auto / Core / Small / Hidden. Rows drag between and within sections; the order is the
  places' order. Every change shows at once; no Apply, so no default mark outside the Reset step. Tooltips name only.
- **Scale** is three card sizes (steps of the design sizes, text from the type scale, never a transform): an
  exception to the guide's 1.1 by the user's word; ADR with the build.
- **Where each card appears**: the row order gives each member a place; "Stands" puts the places across the top or in
  a column at the left. Places, not pixels (see the question).
- **Opens** from View › Group…, from "Group…" at the head of a frame's right-click menu (at that member; Follow /
  Protect and FEAT.482's entries stay in the menu), from the "+N" chip, and from a bindable command with no shipped key.
- **Frames.** `GroupFrames` draws the owner's arrangement only. Deleted: the size tiers (`FULL_MOST`, `COMPACT_MOST`,
  `plan()`, `plan_for()`), the all-cards-or-all-roster switch (`cards_fit()`), `across` and the dead column path,
  the pin menu. The window area (ADR 0235) reads `stands` and keeps clear of the cards as drawn.
- Hiding is display only: heard calls, Save's pick and FEAT.483's offer read `GroupState`, not the view.

## Acceptance

- One window lists every member with Auto / Core / Small / Hidden, the two capacity numbers, the card size and where
  the block stands; every change shows on the cards at once.
- Never more cards than core places and never more shown than most shown; a joiner beyond capacity does not grow the
  block, the "+N" chip counts them and the window lists them under NO PLACE.
- A hand choice outlives a regroup (new ids, another joining order) and a restart; an automatic member never takes a
  hand-chosen member's tier.
- A member leaving the room or dying keeps tier and place.
- The frame's right-click menu opens the same window at that member.
- `GroupFrames` holds no rule of its own: the registry row's forbids are at zero; the old pin field is gone after the
  first save.
- With a group of 5 and of 12 at 1280x800 every window, the inventory too, stands in the window area and covers no
  card.
- Tests: `tests/group_view_smoke.gd`, `tests/group_frames_smoke.gd`, `tests/group_window_smoke.gd` as the design's
  section 5 lists them; rules only, no pictures of a state.

## The user's answer on places (2026-12-03)

Asked "Group cards: set places or free drag?", the user, exact words: "Mmmm, free drag would be nice too. Colours assigned. Visible on the minimap too."
So: cards keep set places as the base and may also be dragged freely; every group member gets an assigned colour, used
on the card and for the member's mark on the minimap (the minimap's group marks read the same colour from GroupView).

## The user's overhaul, 2026-12-09

The user, exact words: "I wanted to get an overhaul of the group manager, the place where your avatar is, planned space
and minimalistic look for the other group memener avatars and configuration manager for the group - who is in, who
supports group manager, (how to turn it on) whom you want to see and how)
My idea was to show may be up to 4 more people in a very small version and the rest may be as simple minimal 3 lines hp,
mana, moves, Manager should allow to hide some players from the group manager avatars shown on the screen. Also there
should be a small button or config option to hide directly when one appears on the screen. new group members appear on
the screen."

And right after: "May be add an option to work the other way around - new member HAVE to be enabled to appear on the
screen"

What this changes in the design above (UX/UI's reading):

- **The block is planned as one place**: the player's own frame and the group under it get a set space of the HUD,
  which the window area keeps clear; the group never grows out of it.
- **Three looks, smaller than today's**: the player's own frame; up to 4 more members "in a very small version" (a small
  avatar with thin bars; the design's core places become 4 by default, and the card is the small one, not today's full
  frame); everyone else as "simple minimal 3 lines hp, mana, moves" (three thin lines and the name, no avatar). Today's
  full frames for the first three go.
- **Hide at once**: a card that appears for a new member carries a small hide button for a short while (and "Hide" stays
  in its right-click menu), so a joiner is hidden without opening the window.
- **New members: shown or asked.** One option in the window, "New members": "appear by themselves" (today) or "wait until
  I enable them". With the second, a joiner takes no place: a small chip says who joined, and a click (or the window)
  enables them.
- **The window** stays the one place for who is in, who is shown and how (small avatar / three lines / hidden), the
  capacity, and the option above.

The user, a moment later: "Not only on the screen, on minimap, on main view etc as grup members"

- **Hidden or not yet enabled means everywhere**: such a member has no card, no mark on the minimap and no group mark
  or colour in the main view; there they look like any other player. One answer for all three (GroupView's
  `shown_as`), read by the cards, the minimap's group marks and the world's group marks. Heard calls, Save's pick and
  the other rules that read `GroupState` still count them as members.

Open, to ask the user once: "who supports group manager, (how to turn it on)" - read as: the window also says, per
member, whether MUME sends that member's data to us (a member is in our group data or not) and how the feature is
turned on; to be confirmed.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after the UI package lands (group_frames.gd, the window area): slice 1 of the design (the owner, the store, its smoke), then frames, window, drag and sizes
Blockers / unverified: none

Slice 2026-12-16 (branch feat/492-group-view-1216, from origin/feat/group-view-492's GroupView): the whole design in
one branch. `GroupView` owns how each player is shown (shipped: 4 core places, 11 most shown, Normal, Across the top,
new members appear by themselves); `GroupFrames` draws `GroupView.arranged()` only (core card: small avatar, name,
thin hp/mana/moves; small: name and three thin lines; "+N" chip; "Name joined · show" chips while waiting; a hide
button on a joiner's card for 8 s; Left column stacks the same place); the size tiers, the roster, `across` as a field
and `profile_group_frames.gd` are deleted, the old `group_frames` field is not migrated; hidden and waiting members
leave the minimap (`GroupView.map_marks()`) and the world's group marks (`party_figures()`); the Group window
(`src/runtime/hud/group_window.gd`, View › Group…, the card's and the player's frame's right-click Group…, the chips);
registry row `group.shown_as`, ADR 0393. Follower lines lost their Pinned/Auto/Hidden menu (outside the window by the
design). Not built: dragging rows to reorder places, free drag of cards (places decided 2026-12-08).
Review fixes 2026-12-16 (review HOLD, branch-review-1216/review-492.md): no hide button for the login group list
(GroupState.forming), a copied profile takes `group_view`, the first save erases `group_frames`, `#window group`,
"Left column" is "Down the side", hidden members leave the minimap and the world's marks (follower_frames_smoke).

## Who is in the group data (the user's question, answered 2026-12-10)

The user, asked what "who supports group manager, (how to turn it on)" meant: "I am not sure if people can disable it in
game or the player has to enable it somehow too."

MUME's help (read 2026-12-10): https://mume.org/help/group says "The health of your group members, where they are, and
details about their states, such as their position, condition, and other affects are automatically shared."
https://mume.org/help/gmcp_group: "Group.<command> are sent from the server as something changes about the player's
group", every field of a member optional but `id`. The pages name no way for a member to switch the sharing off and no
step to switch it on. So: nothing to enable, every member of the group is in the data; the window needs no "supports"
column. A member whose fields MUME leaves out (a "Someone", no hp figures) is shown with what there is. The only switch
is ours: View › Group frames, the window's first control.

## Answer 2026-12-08

The question: "Where each card appears": places set in the window, or dragging cards on the screen? Recommended: places. The order of the rows says which place each member takes, and "Stands" puts the places across the top or in a column at the left; windows stay clear of the cards and a joiner has a place without being asked. Dragging every card anywhere on the HUD and keeping its position is about twice the work (a position per person, joiners with none, windows dodging loose cards, other window sizes) and is not built unless the user says so. Decided by Fable meanwhile, the user may overturn: kept per profile (per character played), not for all the user's characters; a freed core place goes to the next automatic member; followers stay outside the window.

The user's words (tools/accept.py, 2026-12-08-2309.json):

> had no chance to test yet

## Branch review 2026-12-16

Branch origin/feat/group-view-492 (reviewed 2026-12-16): GroupView owner (arrange(), settings stored in the profile) and its 118-line smoke are built (4 commits, new files plus ticket text, rebases clean); left: GroupFrames drawn from GroupView and the old Kind tiers deleted, the map marks filter, the Group window, a registry row and an ADR; main has no group_view.gd.
