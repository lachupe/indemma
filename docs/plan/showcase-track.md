---
status: current
checked: 2026-12-25
---
# Showcase track: the page that asks players to test the alpha

Goal 15 in [the goals](goals.md). The user, 2026-12-25: "Plan the shots. I expect the amount of screenshoting to go down
a bit soon. Land one track for your shots." Ticket: FEAT.779.

## Topic acceptance

- A main page for MUME players: far shorter than the old showcase, one column, large pictures, captions of a few words,
  no room numbers, no developer detail. It says what Indemma is, what a tester can do with it, how to install it, how to
  report a problem and what is still rough.
- A small "Details" link leads to a second page about the map, the three views and how the world is made, written for
  an old MUME player, not a developer.
- Every picture is new, taken from current main, checked at full size (no hole, floating model, black void or
  unreadable darkness) and picked by the user. A place with a visible fault gets another spot.
- The pages say nothing the current release does not do.
- Nothing is made public without the user's word.

## Hardware guidance for the alpha download (FEAT.779, 28 Dec)

Suggested copy for Showcase redesign on Arch

> We’re targeting 16 GB of RAM and a dedicated graphics card with 4 GB of video
> memory, such as the Radeon Pro 5300M. Start with Auto. If memory is tight,
> try Laptop or Minimum. Integrated graphics share system RAM, and we’re still
> testing how well they run.

On Details, explain that the game warns below roughly 14 GB of RAM and still
allows launch (ADR 0469). The 16 GB reference machine is a testing target
(ADR 0465). Avoid promising 3 GB support, specific frame rates or compatibility
with every 4 GB card. Check the packaged build against the
[performance handover](performance-track.md#hardware-requirements-optimization)
before advertising adaptive features.

## Main page shots

| Slot | Shot | How it is framed | First candidates (rooms) | Kind |
|---|---|---|---|---|
| M0 | Top picture | third person, the figure on a road, a landmark ahead, day | 3422, the road below Weathertop, 2434 | world |
| M1 | The Shire | eye level on the road, hobbit holes | 1882, 2434 | world |
| M2 | Mountains and gorge | from above, low enough that no speckle shows | 7646, 7649 | world |
| M3 | A great ruin or town | near the ground, the whole shape in frame | 4951, 3373, 117094, 12132 | world |
| M4 | Underground | eye level inside, lit enough to read | 117163, 117975, 8148, a Moria hall | world |
| M5 | Group fight | full interface, the group and enemies clear | 7644 | interface |
| M6 | The Prancing Pony | full interface, people in the room | 117080 | interface |
| M7 | Whole map with a zone card | the Shire card open | 2434 | interface |

## Details page shots

| Slot | Shot | Candidates | Kind |
|---|---|---|---|
| D1-D3 | One place in high view, third person and first person | 2434, 1882 | world |
| D4 | A room's own words beside what is drawn there | 117067, 942 | world |
| D5 | Discovery mode: the map opening as you walk | 2434 | interface |

The map section reuses M7, caves reuse M4.

## Roadmap

1. **World shots** (M0-M4, D1-D4): 2-3 views per slot, about 25 pictures in one run, daytime, 2560x1600, on the
   rented test machine while we have it, else in a quiet slot on the test machine.
2. **Interface shots** (M5-M7, D5): stand-in MUME sessions, after the world shots.
3. **The user picks.** One retake round for rejected slots.
4. **Draft of both pages** as a private page, then the user's look.
5. **Publish** on the host the user chooses.

## Open

- Host. Recommended: GitHub Pages of the public game repository, from its own branch.

## Old page

[The first showcase](https://claude.ai/artifact/5zsfTzgoHhpKWgfSFhv3YU) (November 2026) stays; it is public and out of
date on the name, the systems it runs on, MMapper and sound.
