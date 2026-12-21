# 0303 — A room's look says its door before a fallback kit does
Status: superseded by 0493
Date: 2026-12-09   Decided by: the bug hunt's coordinator (Fable), the user away
Tags: doors, bake, edges   Tickets: FEAT.144 (the timber pair), hunt lane edgesgate (timber_doorway_smoke)

## The coordinator's words
> what the room's words or look say about the door outranks a kit's default leaf; a kit's leaf is only the fallback.

## Context
A door in a wall of timber look hangs the timber pair in the look's own square doorway (FEAT.144). Two rules of the edge step
put a kit before the look. DoorLook.arch_leaf() asked the face's kit for a leaf of its own before the look's gate. And
KitFace.way_piece() asked every kit of the side for its arch before any look's gate, also the kit a face wears only as a
fallback: a room that states neither kit nor look (a field beside a house) wears its people's kit or the mannish one
(room_kit()'s last branch). So a timber house's door onto a field stood in the mannish arch, and the leaf, fitted to that
arch (FIX.922), was the plain arched leaf: the timber pair hung nowhere a fallback kit stood across.

## Decision
- The leaf: the look's own gate (WallKitRule.look_leaf()) is asked before the kit's own leaf (door_look.py arch_leaf(), its
  mirror door_look.gd).
- The doorway: room_kit() says when a face's wear is the fallback (`fallback`, on the face). Where one face of a way states a
  look and the other wears a kit only as a fallback, the fallback kit gives no arch: the look's gate frames the door
  (kit_face.py way_piece() and look_says(), its mirror kit_face.gd). A kit a room states keeps its arch.
- With one owner of a side's wall (lane walls: kit_face.py one_wall(), `owned_by`) the fallback mark is wear.own()'s (`fallback`,
  the group's where a room takes its group's wear) and follows the owner onto a face that reads it. The owner's kit alone is asked for
  the arch; where the owner wears its kit only as a fallback and the face across keeps a stated look of its own (`inner`), that look's
  gate frames the door.
- The door's own word still comes first (lane leaves' WORD_LEAVES: a curtain is cloth whatever the wall).

## Why
The room's own statement is evidence about that door; a fallback kit is the lack of any. The leaf must fit its opening
(FIX.922), so the look has to win the doorway as well as the leaf or the square gate becomes an arched leaf again.

## Consequences
On the next bake the doors between a room of a stated look and a room wearing a fallback kit change their doorway from the
kit's arch to the look's gate, and hang the look's leaf: by the preview bake's edge table at most about 75 doors (a mannish
kit across a timber, rough, leather or earth look). The walls either side are unchanged. They want a look after the bake.
