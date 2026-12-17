# 0311 — A piece that closes a side fades like a wall, never removed
Status: accepted
Date: 2026-12-10   Decided by: the user
Tags: sides, camera, sight   Tickets: FIX.314, MAPEDIT.877

## The user's words
The Bug Fixes session asked: "Closed sides (87 tickets): a thicket that closes a side is drawn as leaves, and leaves
between the camera and the figure are removed outright (MAPEDIT.877: a forest-edge thicket hid the figure). With the
camera south, most of the south closer vanishes, so the side reads open (FIX.314). Walls in the same cone only fade to
24 %. How should a closing thicket behave?"

The user chose:
> "Fade like walls (Recommended)"

The option read: "Any piece that closes a side follows the wall rule: faded to the wall opacity in the camera-figure cone,
never removed. One sight rule for all closers."

## Context
A closing thicket was drawn through the leaves' material, which leaves out every leaf standing between the camera and the
figure's room (the sight cone, FIX.808). With the play camera south of the figure, the south side's closer vanished
and the side read open (FIX.314, 97453 Valley Side). Walls in the same cone fade to the walls' opacity instead.

## Decision
Every piece that closes its side (the bake's closes bit) follows the walls' sight rule: inside the camera-figure cone it
is drawn at the walls' fade opacity (Palette.FADE_OPACITY), never left out. Leaves that close nothing (trees, crowns,
dressing) keep the leaves' rule and are left out in the cone. One owner: Palette.foliage(material, closes); fact row
side.closer_sight.

## Why
A side with no exit must read closed from where the player looks (FIX.314), and the figure must stay visible
(MAPEDIT.877): a faded closer gives both, as a faded wall does.

## Consequences
A tall closing thicket stands in front of the figure at the faded opacity rather than vanishing. The fade of leaves is a
screen-door (a pattern of kept pixels), not blended alpha, so thickets stay in the opaque pass. Refines the sight cone
of FIX.808 for closers; the choice of what may close a side (the bake's closer kinds) is a separate decision.

## Sources
FIX.314; MAPEDIT.877; the Bug Fixes session's diagnosis of the sides class, 2026-12-10 (cause B).
