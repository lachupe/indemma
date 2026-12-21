# 0097 — Every exit drawn as an arrow is a defect to fix; the arrow count is the layout's measure
Status: superseded by 0500
Date: 2026-10-10   Decided by: the user
Tags: layout, exits, miniatures

## The user's words
> If there is an arrow - there is most likely something to fix. It should be analyzed. If it is possible to make a miniature, that fits into some place and the amount of arrows goes to 0 - win.
> The displaced code should catch ANY DISPLACED rooms. No rule of 10, even rule of 1

Later the same day: "Sometimes it might be instance instead. Or one room squash. Get rid of arrows, as much as possible." And: "This shouldn't be a dynamic rule, this is very much desired movement."

## Context
On the displaced-rule census, exits whose two rooms are not neighbours in the drawn layout were shown as arrows and left
as they were. Example: the Dunland village (13789/13788/13787), which belongs in the free cell between 13784 and 13774.

## Decision
- An arrow (an exit drawn as an arrow because its rooms are not neighbours) is a defect to analyse, never an accepted state.
- The displaced rule catches any displacement: an exit longer than one cell is cut (`space.cut` 2, not 10).
- Fix each arrow with the least change for the same gain: move one room into a free neighbouring cell or squash a room or
  short line; else a space in a free slot. Leave it only with a stated reason (one-way, maze, random or magic exit,
  deliberate cut).
- The finder is an offline tool that proposes; accepted placements are stored in the shipped layers with the arrow they
  remove as evidence and an undo. The game draws them as stated.
- Every layout change reports its arrows (per area, by cause) as the headline number; candidates are ranked by arrows
  removed; the arrows left are listed as to-do items.

## Why
An arrow shows the layout failed to put joined rooms side by side.

## Consequences
Whether a space is a miniature or an instance follows [0023](0023-prefer-instance-over-miniature.md) and
[0044](0044-underground-places-are-instances.md).

## Sources
The coordinator's notes, 2026-10-10.
