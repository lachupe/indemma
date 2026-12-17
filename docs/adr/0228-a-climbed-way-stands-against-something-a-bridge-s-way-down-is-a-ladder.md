# 0228 — A climbed way stands against something; a bridge's way down is a ladder beside the deck
Status: accepted (its free-standing fallback superseded by 0408)
Date: 2026-12-03   Decided by: the user (the bridge rule 2026-11-30, FEAT.272 S4; the support rule 2026-12-02, FIX.795)
Tags: ways, bridges, layout, bake

## The user's words
> this ladder down, could it be attached on the side of the bridge? WE should do this for all bridges with exit down, really

(MAPEDIT.1296, room 667, 2026-11-28; at acceptance, 2026-12-01: "Its half hidden below the bridge and also IN STONE".)

> the exits up are not attached to the walls

(REQ-13, room 11426, 2026-12-01.)

> I only reported two, but the issue was general. All exits up and down were like that. And the bad things are - square form, unnatural. No connection between up and down.

(FIX.795, 2026-12-02.) The bridge rule itself was decided on 2026-11-30 and recorded in FEAT.272 as S4: "the default is a ladder BESIDE
the deck, at the end nearer the lower room, its foot on the bank or a pier ... Through the deck only when the words name a hatch or a hole
in the bridge. Named stairs become a flight down on the bank. This replaces today's THROUGH_DECK behaviour".

## Context
A climb, a ladder or a rope stood wherever the room's rectangle put it: in a field's corner (11426: two poles beside the castle), half under
a bridge's deck and in its bank's rock (667). Nothing the rules read said where a wall, a face, a model or a deck side was. Bridges sent
every ladder, rope, trapdoor, hole and winding stair down through the deck (RoomWays.THROUGH_DECK), or hung a ladder at the middle of the
deck's side reading the ground at one point (WayRules.off_deck_way()).

## Decision
- A way that is climbed (climb, ladder, rope, rope ladder) stands against something, and its record says what (`support` in
  data/world/ways.json.gz, written once by the way bake, WayRules.lean()). The rules look, in order: a hand's or an entrance's model on the
  way, or the far room's frame front beside the room; a cliff or wall face of the room's sides; the tree a room up a tree stands in; a
  deck's side. The way is moved there, its back to the support, facing away from it. With none in the room the way takes a kind that
  stands free (stairs where the way is worked, a slope else) and its record says `branch: "no support"`. A hand's place keeps its spot.
- A bridge's way down: a ladder beside the deck, at its end on the bank (a hand's bare point for the way chooses the end and the edge),
  hung just past the deck's edge, its foot on the bank where the land under its whole line is no higher than its foot, else on a pier at
  the river's surface; through the deck only where the words name a hatch, a trapdoor or a hole; stairs or a slope the words or a hand
  name are a flight down on the bank. Where no ladder drops from beside the deck the flight on the bank stands, `branch: "no support"`.
- Two cave rooms side by side on two storeys whose rock holds no passage (a room under the upper room) climb at their shared side: a
  ladder against the lower room's wall up through its ceiling, the upper room its arrow (`branch: "climb at side"`); never steps in rock.

## Why
The user's words above: a ladder in the open or in stone is not a way; all bridges with a way down take the one rule.

## Consequences
Deletes RoomWays.THROUGH_DECK and beside_bridge(), WayRules.off_deck_way() and the game's `off_deck` drawing. Refines 0098 for the deck
pairs and the climbed kinds; 0108 (the room under a bridge) stands. The game draws the record's spot and reads `support` only. Open: the
ladder's look beside a deck (the drawn rope ladder's rungs follow its frame, FIX.795 B2 step 2), and FEAT.272 S2's choosing rules, whose
ADR supersedes 0098.

## Sources
FIX.795 step 4, FEAT.272 S4, MAPEDIT.1296, REQ-13; tools/found_gd/ways/way_rules.gd (lean(), climb_at_side()), tools/found_gd/ground/ground_ways.gd
(deck_ladder()), tools/found_gd/ways/room_ways.gd (deck_mode()).

## Amended by the user, 2026-12-04
A way down from a tree deck takes the bridge's rule. Asked whether ADR 0228's rule (a bridge deck's way down is a ladder beside the deck)
extends to tree decks (106703 Creaking Boughs drew a rock scree slope from the words of the room below), the user answered:

> Yes, ladder or rope (Recommended)

So a way down from a room up a tree is a ladder or a rope beside its deck, never a walked slope or flight from the words of the room below
(FIX.879).

## Applied to waterfront decks, 2026-12-17 (FIX.1200)
The user, about the pier 110713, whose way down the bake had freed to stairs through its deck:

> this concrete squarew block as exit down is strange here. ladder would be better

A waterfront's deck over its water (a pier, a dock: the way's kind from `deck_over_water`) is a deck under this ADR's bridge rule.
Its way down is a ladder hung beside the deck, never a column through it. Unlike a bridge, a pier has no bank at its ends, so the
ladder hangs past the end it runs out to: the water side facing its land end, or the water side nearest a hand's bare point. Its
foot rests on the water's surface, or on the ground where that stands higher. The deck's width does not move it. One deck rule
tells both kinds of deck (bake/ways/deck_ends.py deck_of()). Decided by the FIX.1200 worker under this ADR.
