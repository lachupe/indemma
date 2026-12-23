---
id: "FEAT.735"
kind: "feature"
status: "open"
priority: "P2"
area: "geometry/exits"
renamed_from: []
owner: "unassigned"
verification: {}
requests: []
---

# FEAT.735 — Doors show what happens to them: broken, bashed, blocked, locked and unlocked, on the leaf, in the exits line and by the figure's hand
## Goal and scope

Parent: [FEAT.141](FEAT.141.md) (exits and openings), package 12.

The user, 2026-12-23 (verbatim): "Interesting question - do we have logic for blocking doors, bashing&breaking doors when
they then shatter and exits show that the exit is broken? Do we have animations for locking and unlocking?" After the answer:
"I guess we uncovered a gap and new required FEAT ticket for the exits. Add to exits track".

Read in the code on 2026-12-23 (not tried in a running game):
- `DoorState` knows open, closed, locked, iced, blocked, broken, molten and unknown, from `MMapper.Room.Door` or a learnt refusal.
- The door row names the state and has the buttons bash, break, pick, block, lock, unlock.
- The leaf knows only open and shut (`WayLid.set_door_open()`): locked and blocked look shut, broken looks open.
- The exits line gets a yes or no for open (`map_explorer.gd`, the entry's `open`), so it cannot say broken, locked or blocked.
- No figure animation or sound for lock, unlock or a hit on a door.

Outcome, in this order (proposed by the House kit small session; the user asked for the ticket, not yet for this order):
1. **Broken**: the leaf bursts into planks (iron: bends and falls), a splintered remnant stays on the hinges, the way stands open,
   and the exits line says "broken". Whoever arrives later finds the remnant without the burst.
2. **Bashed**: the door shakes and drops dust at each hit seen, the player's own or another's.
3. **Blocked**: a wedge or rock stands against the leaf. Iced and molten get their own look in the same place.
4. **Locked, unlocked, picked**: a short hand movement at the lock and a small turn of key or bolt.
The exits line words every state DoorState knows.

Constraints:
- A hidden door's state, wreck, shaking or sound shows only once the player knows the door (Discovery). An unknown state adds nothing.
- The game decides only the state, the bake the door's look (FEAT.217). The effects are drawn by the game from the leaf that hangs
  there and need no bake.
- States come from typed packages, never from a line another player can fake (FIX.1330).
- The state is one fact with one reader: door row, exits line and leaf read `DoorState.state_of()`.
- Sounds belong to FEAT.550 (doors, locks) and FEAT.584 (bash, pick), started from the same events.

Fact and owner: new: way.door_state, owner `src/runtime/features/door_state.gd` (`tools/facts.py who` finds none today).

## Open before building

- When MUME calls a broken door whole again, and what the client is told of a door broken by somebody else or out of sight.
- Whether a hit on a door arrives as a typed event. If not, it is added in mumetext (indemma-libs) first.
- Which hand movements the animation library holds (`docs/current/animation-library.md`: door pick, Interact).

## Acceptance

- For each of open, closed, locked, blocked, iced, molten and broken the leaf and the exits line show that state, on both sides of the door.
- A door that breaks in sight bursts once. Entering a room whose door is already broken shows the remnant and no burst.
- A repaired or shut door hangs whole again.
- With Discovery on, an unknown hidden door shows, sounds and says nothing in any state.
- Wooden, iron and double leaves, a gate and a hatch each have a broken look or a stated fallback.

## Validation

Smokes to write: each state on a made door from both sides, the burst once, arrival at a broken door, the hidden door
under Discovery, the exits line's words. Pictures of broken and blocked for the user before the rest is built.

## Handoff / resume

Updated: 2026-12-23 (House kit small)
Implemented: nothing
Next action: refine (the three open points), then step 1. Suggested to the user after Fornost and the Havens; no date set yet.
Blockers / unverified: the open points above
