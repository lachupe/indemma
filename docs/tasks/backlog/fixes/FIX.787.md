---
id: "FIX.787"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.787 — ceilings_smoke hall crowns and shell rounds (FIX.764 ceilings (b))
## Goal and scope

FIX.764's "ceilings (b)": two of ceilings_smoke's reds on main that a crash had hidden (log of main's run: `764-ceilings_smoke.log` in the storage's tmp folder).
The door leaves over the floor (34286, 34302, 750, 112155) are not this ticket (fix/door-threshold-764). Linked: FIX.764.
Paths: `src/runtime/rooms/room_ceiling.gd` (join_open_rooms), `tests/ceilings_smoke.gd`, `tests/ceiling_halls_smoke.gd`.

## Acceptance

- A room joined to a hall (FIX.691) takes the hall's height and kind, not its span: the hall's box stays its read rooms'.
- The rounds round a cave shell's room check that the shell roofs it, and check RoomCeiling's own rules on it with the shells withheld.

## Validation

ceiling_halls_smoke (fast) passes with a new rule check; ceilings_smoke on the map: the three reds below are gone, the door-leaf reds
remain (not this ticket). `tools/quick_gate.sh ceilings_smoke`.

## Decisions and evidence

### ceilings (b)

- **37246 Hall of Lore, 13 rooms all crowned.** The readings name 9 rooms (3 by 3); join_open_rooms() (FIX.691) joined Azaghal's Way,
  Avenue of Balin, Lore Stairs and A Dwarven Road, one at each side, and merged their cells into the hall's box: a 5 by 5 box, so the
  vault spanned 80 m over a 48 m hall, sprang 7 m up the hall's own outer walls and stood within 0.3 m of its crown over every row.
  Cause at the source: a joined room widened the hall's span. Now it takes the height and kind alone; its ceiling runs on from the
  hall's edge (the profile is clamped there, so the two meet). After: 7 of 13 crowned (middle row, the two arms along it, the two arms
  whose vault turns to run along them), no ridge apart. Rule check in ceiling_halls_smoke.
- **9242 The Great Hall, "rooms": 0** and **112064's dark ceiling not built** (and the crash at ceilings_smoke.gd:469 after it): both
  are rooms of the bake's cave shell (FEAT.212/453). MapRoomView.set_ceiling() stands aside for a shell's room
  (CaveRoomField.takes_ceiling()): the shell bakes its rock, its dark (`ceiling_unseen`, bake/cave_shell/space.py) and its one dome.
  No code fault; the smoke still asked RoomCeiling for them. The rounds now check that a shell's room shows no ceiling of its own and
  build the round again with the shells withheld (what the game draws without a bake) for RoomCeiling's rules: 9242 6 of 16 crowned,
  112064's dark passes. Whether the shell's dark over 112064 looks right needs the bake (tests/test_cave_shell.py holds the shell's rule).
- **716 SCRIPT ERRORs** (main too; probe_of() on a null mesh, from Round 1 Kizdin Crafts): a room of a vast place under its dark has a
  ceiling node with no mesh (RoomCeiling.build(), "envelope_dark": the place's canopy is what hangs over it). The surveys read every
  ceiling's mesh; they now look overhead only where the room draws a ceiling of its own (drawn_ceiling()).

## Handoff / resume

Updated: 2026-12-02 (local)
Commit: see branch fix/hall-crowns-764
Implemented: hall box kept to its read rooms; shell rounds in ceilings_smoke.
Validation: ceiling_halls_smoke ok (14 checks); ceilings_smoke: the three ceiling reds and the SCRIPT ERRORs gone; the door-leaf reds remain (fix/door-threshold-764).
Next action: land.
Blockers / unverified: the shell's own dark over 112064 shows only in a bake.
Closed/marked by the wide round 2026-12-03: landed f1ee5cd1c, d2210b087 (ceilings_smoke, tests/ceiling_halls_smoke.gd); the shell's own dark over 112064 shows only in a bake. Status needs-verification.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-02; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/hall-crowns-764
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## 2026-12-09: the new bake's ceilings_smoke reds are FIX.1019

17 checks of ceilings_smoke are red on the first bake after the edges port (a read rise not drawn under a cap; rounds 34285
and 37246: ceilings over openings onto nothing, 37349 with no ceiling). They are filed as FIX.1019, not here.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you look at room 37246 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

The user's words (tools/accept.py, 2026-12-17-2313.json):

> done, close
