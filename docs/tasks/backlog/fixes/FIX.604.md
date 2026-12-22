---
id: "FIX.604"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.604 — Gem gates hang no door leaf: the Dunlending village's hidden door stands open, 1089's doors have none
## Goal and scope

A gem's gate hangs no door leaf. At the Dunlending village (gem.dunlending-village) the way in is 12998 south, a DOOR
with the HIDDEN flag on the map: until found it should read shut (drawn as wall or a shut leaf, design section 3.4), but
the pictures after landing s1121a show an open gateway. At the Blackened Outpost (MAPEDIT.1089) 111503 east and 111659
west are DOORs (want a shut/openable leaf), 112378 north has no door (an opening; its exit table row says leaf double:
correct the row to way opening / leaf none, or gate with no leaf).
This is step S7 of docs/tasks/sockets/design.md (door leaves from the exit table; FEAT.324) arriving early: the bake ties
each table exit to its gate (`approaches`), the game hangs a leaf in each gate whose exit has a door and turns it with
the exit's state (DoorLook.seen_leaf(): shut, open, hidden = shut and drawn as wall, outward swing).

## Acceptance

- Every gem gate whose game exit has a door shows a leaf in the door's state; a hidden door reads shut/wall until found.
- An exit with no door: no leaf.
- Pictures at 12998 and at 1089's three ways in.

## Validation

Rule smoke on a fixture gem with a door, a hidden door and no door. Off-screen pictures. Bake only if the sockets row
needs a new field.

## Decisions and evidence

Map: 12998 south DOOR+HIDDEN; 111503 east DOOR; 111659 west DOOR; 112378 north none (read 2026-11-21 from the map).

## Handoff / resume

Updated: 2026-11-21 CET
Commit: branch fix/604-gem-leaves (see the last commit)
Implemented: cause: PalisadeRing.of_row() stood only the ring gate's frame model; the leaf a ring gate gets in a miniature comes from the
room's own side door (DoorLeafDispatch "palisade_gate", ring 3), and a gem's gate is no room side, so nothing hung one. Fix: GemStand.hang_gates()
hangs the ring gate's own leaf (FenceDoors.build_fence_doorway(), ring) in each gate of a gem's ring (PalisadeRing.gate_frames(), the same spot
build() stands the gate model at) whose game exit from the entering room has DOOR (read from the map's exits, so a hidden one not yet found
gets a shut leaf too); no DOOR, no leaf. It hangs in the entering room's view under GemGate_<dir> (Door.GEM_GATE), where
RoomDoors.door_leaves() finds it, so DoorState opens/shuts it with the exit; Door.fixed makes it always swing outward (the user, 2026-11-19).
A hidden door hangs as the gate (FIX.512: gates anyone sees hang as themselves), shut until opened. gems_hand.json: 112378 north is now way
opening, leaf none (no door on the map). No bake: the sockets row's `enclosure.gates` [{side, offset, room}] and `space` already carry what
the game needs; the gems_hand edit takes effect with the next landing bake (S1b/S2 package).
Validation: tests/gem_stand_smoke.gd _gate_leaves() (door, hidden door, no door; the leaf found by door_leaves(), swings outward when
opened as from the room); pictures at 12998 outside:south:12 before (open gateway) and after (shut leaf filling the gate); look:south shows
the open field both times (the camera does not face the camp). quick_gate plain + handover_check on arch.
Next action: coordinator review and landing; 1089's pictures after its package lands (111503 east's door, 111659 west's door, 112378 none).
Blockers / unverified: 1089 not pictured (its row is not drawn on main yet).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: needs-review; 7896a22ce6 door word names leaf, secret known; a233975447 gate panels
