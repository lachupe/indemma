# 0380 — Local sound and reverb follow the listener through known open exits
Status: accepted
Date: 2026-12-15   Decided by: Sound for the user's spatial audio request
Tags: audio, sound, doors   Tickets: FIX.1163

## Evidence
The user asked for directional sound in FEAT.454 and for “spatial direction, room audibility, distance and reverb consistency” in FIX.1163. The [Sound review](../plan/sound.md) records the gaps.

## Context
A drawing could sound through a wall even when its written equivalent was silent. A door had no effect on a neighbouring smithy. Missing room views caused indoor spaces to sound open. Turning or walking after a combat sound started left its initial gain fixed.

## Decision
The local listener is in the body's room except while peeking, when it follows the ghost's room. Ambience, place activity, point sources and the World reverb follow that listener. Music follows the body's zone. A change of viewing target alone leaves the listener in place.

RoomHearing follows known outgoing exits. A mapped door on either face of a paired exit transmits only when DoorState reports it open from one face. An unknown door state counts as shut. In one frame, a change of storey needs an up or down exit. A loop can cross two exits, a call or place bed one. Select again on room or map changes and every half second. Ordinary fades still apply.

Keep one place bed. The room's own place wins. Otherwise choose the closest reachable neighbour by its drawn centre, breaking ties by sound ID. Its share is at most 30%, tapering beyond one grid cell to silence at two. Place beds remain a centred layer. The room reading compiler already excludes a matching place bed when the words give a specific point.

A call with a named side sounds at the centre of that part of its source room, including a named height. Prefer an audible named side over a diffuse reading for the same ID. Diffuse calls and stingers keep their random bearings. Point loops keep their nearest point. Both points and placed shots use the same distance gain and high-frequency roll-off as the listener moves. Shots outside their reach release their voices.

Read sky from the baked room rows. Reconsider the acoustic class when the listener changes rooms, the catalogue changes or the baked rows are replaced. Only the World bus gets reverb.

## Consequences
The rules limit transmission to information the client already has. Unseen door states can make another room quiet. No sound-specific door memory, text parsing, acoustic simulation or new bake is required. The listener still needs to judge the balance and fades by ear.

## Sources
[FIX.1163](../tasks/backlog/fixes/FIX.1163.md), [ADR 0042](archive/0042-bake-decides-door-look.md), [Sound contract owners](../architecture/where-things-are-decided.md).
