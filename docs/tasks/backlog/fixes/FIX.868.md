---
id: "FIX.868"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "75d088fcb7fe 2026-12-04"
stage: "shots"
branch: "fix/remount-868"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.868 on a main checkout with a Godot slot"
prove_by: "combat_smoke,riding_smoke"
---

# FIX.868 — After ZBLAM the player's figure stays behind on the ground while the remounted pony walks on; 'You find and remount a pony' is not understood
## Goal and scope

The user, 2026-12-04, live (Bree, Jester's Corner, riding a pony): "I zblamming, was lying on the ground, presesd north
and in game actually moved. in indemma i somehow got stuck in the room S and my pony went north?" MUME's lines:

    > north
    ZBLAM! A pony doesn't want you riding him anymore.
    You shake off your daze and start looking around for your mount.
    You find and remount a pony, and begin to ride again.
    > north
    Craftsmen's Alley ... A pony is standing here, ridden by you.

The ZBLAM unseated the figure (CombatStates "thrown": knock_down_actor(), saddle cleared in EntityView.set_pose); the
remount line is in no table (no "remount" anywhere in src or data), so the figure stayed unseated and down; on the next
move the pony (Room.Chars: "ridden by you") went with the room while the player's figure was left behind on the ground
in the room before. The state word said "riding" (Char.Vitals ride).

Fact and owner: whether the player's figure sits its mount: EntityView.saddle (set_mounted); its writers to list with
`tools/facts.py who`. The rule to hold: when Char.Vitals or Room.Chars says the player rides, the figure is in the
saddle of that mount, whatever line came before; a down figure never stays behind when the player's room changes.

## Acceptance

- ZBLAM, the daze line, the remount line, then a move: the figure rides the pony into the new room.
- A player's room change always takes the player's figure along (down or not), never only its mount.
- "You find and remount X" is read (MMapper's combat events or the client's table), as a mount event.

## Validation

combat_smoke or a walker smoke with the exact lines above; the user's look live.

## Decisions and evidence

- Related: FIX.866 (the figure stayed down ~15 s after ZBLAM; on fix/login-window-centre, a fall now: up after 1.6 s),
  FIX.867 (spammed moves leave the mount running on the spot).
- Picture: the user's screenshot of 2026-12-04 (session images, 7.webp).

## Handoff / resume

Branch fix/remount-868 (on fix/run-in-place, FIX.867), 2026-12-04:

- Cause: seat_player() (Room.Chars' pair) seated the player's figure while it still lay from the ZBLAM knockdown
  (want "bashed"): BodySaddle.carried()/follow_mount() follow only a rider in the ride pose, so the mount walked on
  alone. Nothing reseated the figure when it got up to "riding" either (no remount line read).
- Fix: BodySaddle.set_mounted() gets the rider up into the saddle (seated is up, whatever came before);
  EntityView.set_pose() emits saddle_wanted when MUME's word is riding and no mount is sat, and
  RoomOccupants.seat_own() seats the player on Room.Chars' own mount (one path, seat_player()); CombatFeed/
  CombatStates read `self` `remounted` as up and riding.
- Test: tests/riding_smoke.gd remount_checks() (map part): ZBLAM, remount event, steps both orders (Set then
  position, position then Set), the figure in the new room in the pony's saddle.
- MMapper change still needed (indemma-libs, mumetext CombatLines.cpp, not made here): a SELF phase REMOUNTED,
  "remounted", for `^You find and remount (?<t>.+?), and begin to ride again\.$`, target = the mount (beside g_stood);
  CombatLines.h's SELF list and the spec line. Until then the room change and the getting up reseat the figure.

Updated: 2026-12-04 CET
