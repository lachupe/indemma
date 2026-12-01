---
id: "FIX.775"
kind: "fix"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
---

# FIX.775 — One-sided secret door in a kit wall never shows: the bake runs the kit wall whole on both faces
## Goal and scope

A door that is a secret from one side only (MapPresentation.one_sided_face(): the map's HIDDEN + NO_MATCH case, and a hand's
`one_sided_doors`) must show from one side and not the other. Seen at MAPEDIT.600, The Grand Hall of Red 3773 (Fornost).
- The user: "is this rooms only exit south secret from both sides? Why is there no door?"
- The hand entry (readings.json mume:4502522 north) makes it a secret from the Courtyard 3769 only.
- After the s1201l bake, the courtyard shows a wall (right). The hall's south wall is still the kit's carved relief panels running
  whole, with no door, whether Discovery is on or off.

Cause, traced 2026-12-01:
- The client is right. door_entry() gives the hall shown_face 1 and the courtyard shown_face 2. DoorLook.family_in_wall() makes
  it a "wall" leaf: a DoorSlab of the kit's wall, 1.97 x 4.15, 1.0 deep across the side line. RoomDoors.dress_one_sided() lays
  the timber leaf, posts and lintel on the hall's face (0.06 proud of the slab).
- The bake does not know a one-sided secret at all: nothing under bake/ reads one_sided_doors or the NO_MATCH rule.
  side_frame.whole_of() runs a secret's kit wall WHOLE over the way where its leaf is a wall leaf (D4: "a secret's wall runs
  whole and is not framed", the user, 2026-11-08). It does this for both faces, so the kit's relief panels stand across the
  doorway on the hall's side and hide the dressed leaf.
- MAPEDIT.132 (A Slimy Tunnel 1128 / A Damp Passage 1129) is the same rule on a wall that is not a kit, which is why it showed.

Scope: make "secret" a property of a FACE for a kit wall. A one-sided secret lays the kit's doorway (kit_door) on the shown face
and the whole wall on the hidden face. Or it lays the whole wall with the doorway cut on the shown face only, so the slab is
seamless toward the hidden room and a framed door toward the other. One rule in bake (side_kits.way_through()/side_frame.whole_of())
reading the same one-sided rule as the client: a shared reader of the map's NO_MATCH case and the hand's `one_sided_doors`,
not two copies. Owned paths: bake/side_kits.py, bake/side_frame.py, src/runtime/rooms/room_doors.gd (dress_one_sided()),
src/shared/map/map_presentation.gd (one_sided_face()).

## Acceptance

- From the room a one-sided secret is hidden from: the kit wall runs whole, with no frame and no seam.
- From the room it is an ordinary door from: a door in the kit's doorway, its leaf turning, as any door in that kit.
- One reader of "one-sided" for bake and client. A rule test over the shipped map: every one-sided secret in a kit wall has a
  doorway on exactly one face.

## Validation

tools/quick_gate.sh with the side-kit bake tests and door tests the change touches. After the package bake, captures:
3773 `side south` and 3769 `side north` (with `@discovery off` and on), and 1129/1128 for MAPEDIT.132.

## Decisions and evidence

- Probe: <storage>/cities-icons/door600/door600_probe_nodes.gd (MapRoomView of 3773 alone: DoorLeaf + four one_sided=1 timber pieces built).
- Pictures: <storage>/cities-icons/after-s1201l/out600, out600off.
- D4 (the user, 2026-11-08) stays for two-sided secrets.

## Handoff / resume

Updated: 2026-12-01 (+01:00)
Commit: none
Implemented: none
Validation: none
Next action: find where side_compose/side_kits learn `secret` for an edge, and add the face it is secret from.
Blockers / unverified: how many one-sided secrets stand in kit walls on the shipped map (a census, first step).

2026-12-02 ~01:40, the Release build session, branch fix/gem-sides-held-775 (needs a bake to show):
- side_one_drawer 117986:north, the class: a side a gem in its socket draws itself (side_city.gem_keys(): gem.bree,
  replaces sides, hedge enclosure, on cell 213,-78) went into side_pieces.run()'s local `city` set and got no piece,
  but side_pieces.bin's header lists only drawn keys, `city` (the city's OWN keys), `interface`, `land` and `held`:
  every gem side with no piece reached the client as no record. run() now holds a gem's closed sides "gem"
  (GEM_HELD), which the client counts as the bake's (held, not CLIENT_HELD). tests/test_socket_bed.py
  test_a_gems_closed_side_is_held_by_the_gem (fails without the change). After the package bake: side_one_drawer
  green, and doors_census and the closers census unchanged or explained.
