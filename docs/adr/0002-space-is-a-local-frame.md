# 0002 — A space is a local frame with members and Portals, not an anchored room

Status: proposed (the user, 2026-10-21, FEAT.76 grilling); the design is FEAT.83.

## Context

Today a space hangs off an anchor: the outside room that leads in, a side, and the room it leads to. The door is
chosen from that (`OpsMembership.best_door()`), the footprint must stand within 16 cells of it, and the rule spaces'
ids are made from a room (`house:map:1773`, `stack:`, `patch:`). Taking the anchor room out, merging two spaces or
splitting one is therefore awkward, and a hand position stated in a frame is dropped silently when the frame
changes. The user edited only through agents, unsure what hand edits would survive.

## Decision

A Space (CONTEXT.md) is a local coordinate system with member rooms and a stable id and name:
- Membership is all that joining or leaving changes. A member is laid out in the space's coordinates; its world
  position (MMapper's cell plus any world hand position) is unused meanwhile and applies again when it leaves.
  A room has two positions only: in the world and in the space it is in.
- Each way in has a Portal: its own position, size and look in the frame round the space, placed automatically
  and movable and stretchable by hand. One-way ways out need none. A Miniature is a space whose Portal shows a
  window into it; otherwise it is the same.
- Ids are their own (`space:<name>`), names from map knowledge or made up ("a village in Dunland #32"); spaces
  nest (Moria and its halls). Existing ids are rekeyed once by a tool.
- The found rules keep finding spaces as today and emit the new shape; the hand wins over a rule.

## Consequences

- Moving rooms between spaces keeping their arrangement (`mlift`/`mput`), `smerge` and `ssplit` become membership
  changes plus one coordinate transform.
- Touches the layout (placement, nesting, storeys), the found rules and found.json, the overlay schema
  (hand layer `layout_hand.json`), the bake's spaces input and the editor. Built behind FEAT.83's map of today's
  anchor uses, with an adviser review before the rebuild.
- The shipped map and its existing instances should look the same afterwards; tests guard that.
