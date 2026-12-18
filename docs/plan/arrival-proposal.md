---
status: proposal
checked: 2026-12-18
---
# Arrival: the start place built in Loading, no hold in play, the placed things baked

A proposal for the user, part of the Loading topic ([loading-track.md](loading-track.md), ADR 0404). Tickets: PERF.154
(the stalls), PERF.148 (the arrival hold it replaces), FEAT.664 and FEAT.655 (rooms and side tiles as baked chunks),
PERF.137 and PERF.95 (the arrival ring).

## The user's words (2026-12-18, laptop, in order)

1. On what PERF.154's stalls look like: "shadowy look on the screen, minimap without a map i think and avatar image drawn
   etc. But not main map". At login and when leaving the Blue Mountains instance.
2. "Well, hold it in the loading screen instead. I mean we do not know where the char will end up being? It does not
   help much really. Offline chars start in BM. Online chars have their zone specified in account menu. Do not log a
   char BEFORE ready to show his place. keep loading progress. Right now it looks broken"
3. "I'd prefer to show the place and let the char move, actually."
4. "Why do we need this hold at all?"
5. "What are we rebuilding? Full rooms? Can we find out what costs most for rebuilding and prebuild full map in loading
   screen before logging in?"
6. "Ok, write a proposal and finish the other things first."

## What happens today

PERF.148 (on main since 2026-12-18) does two things on an arrival (login, relocation, leaving an instance) when more
than half of the window, at least 30 rooms, is left to build:

- **The building budget.** The fill gets up to 50 ms a frame instead of about 7 ms. This is what made a place finish in
  about 5 s instead of 35 s of wall time on the laptop.
- **The hold.** The view is drawn through a camera that sees only the sky until the window is built. This is what the
  user saw as broken: a dark screen with the HUD and avatar on it, nothing to do.

Measured on the laptop (balanced profile, Mobile renderer, 2026-12-18): every login built 112 rooms in 4.9-8.6 s with
the view held. In the held frames (59 ms each, main thread busy 53 ms, GPU 3.3 ms) the work was:

| part | share |
|---|---|
| placed things: grass settle 7.0, cover settle 6.2, dressing 7.9, props 5.7, side pieces 5.2 | 33 % |
| draw | 11.5 % |
| the room ladder | 10.9 % |
| land | 7.1 % |
| minimap | 3.3 % |
| room shell (walls, floor, ceiling) | 2.3 % |
| ground | 2.1 % |

The walls and floor are cheap; what is placed in and round the rooms is the cost, nearly all on the main thread.

The whole map cannot be built before login at runtime: 30,057 rooms at about 1.1 MB each in the rooms cache is about
33 GB (the laptop has 30 GB), and about 20 minutes at 45 ms a room.

## Proposal

1. **No hold in play.** Remove the view hold (ViewHold, MapWindow.note_building's hold, `hold_release`); keep the
   arrival's building budget. On a relocation or an instance exit the place shows as it builds and the character can
   move at once (the user, 3). Fact `view.arrival_hold` is retired; an ADR records that it replaces PERF.148's hold.
2. **The start place built in Loading, then the login.** The start place is known before the login: an offline character
   starts in the Blue Mountains, an online one in the zone the account menu names (the user, 2). A Loading step
   "Building the start place" builds that window (about 112-200 rooms, about 5 s on the laptop) behind the loading
   screen with its progress; Play opens and the character is logged in only when it is built (ADR 0404: everything
   loaded before the player is let in). If the game then puts the character elsewhere, case 1 applies.
3. **The placed things move into the bake,** so that an arrival only uploads ready pieces: FEAT.655 (side pieces, lands
   next), FEAT.664 (rooms as chunks: walls, pieces, cover, faces), then grass, cover settling, dressing and props, the
   third of the arrival work above. This is what makes every arrival fast, not only the first.
4. **Measure every arrival.** The perf tour's arrival legs report the time from arrival to the place shown, on the test
   machine and the laptop (balanced profile only: the user, 2026-12-18, "No, it crashes. We will have to measure
   everything without the performance profile.").

Order: 1 (small, on its own), 2 (needs the account's start zone in the client), 3 (with FEAT.664 after FEAT.655).

## Not proposed

- Building the whole map before login (above: memory and time).
- The loading screen during a hold in play (built on branch perf/hold-progress-1218, not pushed): the user prefers to
  see the place and move.
