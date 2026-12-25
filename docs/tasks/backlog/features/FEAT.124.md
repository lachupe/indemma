---
id: "FEAT.124"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.124"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.124 — Bridges: turns (L shape), narrower, longer, arched, and models from their words
## Goal and scope

Today a bridge deck (`src/runtime/bodies/object_bridges.gd`, `ObjectBridges.build_bridge`) fills its own room:
16 units long from one way in to the opposite one, 12 of the room's 16 across (`RoomWays.DECK_WIDTH`,
`tools/found_gd/ways/room_ways.gd`), flat, and straight. A bridge that turns a corner across two cells (MAPEDIT.146, Redhorn)
is drawn as two straight pieces. The user (2026-10-27) wants bridges to:

1. **Turn**: an L-shaped deck drawn as one continuous piece across two cells, rails round the turn.
2. **Be narrower** than 12 units, **while every one in the room still stands on the deck**: the player, the group,
   mobs and items placed in the room keep standing places on the deck itself (along its length, in single or
   double file if needed), never beside it in the air or the water. The width is tuned with the placement, not
   alone (see `indemma-everyone-in-plain-view`).
3. **Be longer**: the deck starts a little inside the neighbour rooms (an abutment/landing reaching into the bank
   cell), not exactly at the cell border, so it reads as resting on land.
4. **Arch**: a rise along its length instead of a flat line; how much from its build (a stone arch high, a plank
   bridge slight, a rope bridge sagging, a natural rock bridge as its words say). The standing places and the
   walk follow the curve.
5. **Look like their words**: more models and builds, chosen from each bridge room's description.

Owned paths: `src/runtime/bodies/object_bridges.gd`, `tools/found_gd/ways/room_ways.gd` (deck width, standing places), the
placement of people/items in a bridge room, the banks' raise under the deck (`MapElevation.controls()`), bridge
props in `data/things/prop/`.

## Acceptance

- An L-shaped bridge is drawn as one continuous deck with its railings round the turn; the MAPEDIT.146 bridge
  uses it.
- Decks are narrower than today; a smoke places a full group plus mobs in a bridge room and finds every one on
  the deck, none off its edge.
- A deck's ends reach a short way into the neighbour rooms' cells and sit on their ground.
- Decks arch by build; a walk across stays on the deck surface.
- A bridge catalogue: every bridge room (rooms on a deck, not "Under the Bridge" or "Trail by the Bridge") read
  from its words into a kind (plank, stone arch, covered, suspension/rope, log, natural rock, tree bridge,
  drawbridge, ruined, causeway span...), with a `data/things/prop/` entry per kind: lore, the rooms, why, and a
  generation prompt where no model fits (Meshy/Tripo only with the user's yes on list and price).
- The named bridges keep their own looks (the Last Bridge, the Brandywine Bridge, the Covered Bridge over
  Loseithel, the Gilded Suspension Bridge, the Mighty Tree Bridge, the Graceful Bridge's white-tiled arched roof,
  the Curving Bridge's hedges and curves).

## Validation

Smoke for standing places on a narrowed deck (group + mobs); smoke for an L-shaped deck across two cells and its
rails; bridge catalogue check that every deck room has a kind; quick gate on arch; off-screen pictures of a few
named bridges for the user.

## Decisions and evidence

- 2026-10-27, user: turns (L form); narrower; longer, starting slightly deeper in the neighbour rooms; arched,
  not a plain straight line; more models; narrower bridges must still place everyone entering the room on them.
- What exists: deck builds from the words (planks, stone/marble slabs with parapet, rope, logs, natural rock,
  covered, pilings) in `object_bridges.gd`; models `assets/nature/naturekit/bridge_wood.glb`,
  `bridge_stone.glb`, `assets/props/meshy-singles/Single_Footbridge_Stone.glb`,
  `assets/props/meshy-singles-d/Single_Rope_Bridge_{Long,Mossy}.glb`; FEAT.120's dwarven causeway briefs.
- The map has 158 rooms with "Bridge" in the name; about 60 are on a deck (the rest under, beside or near one).
  Their descriptions are rich (e.g. 111186 On a Graceful Bridge: white-tiled arched roof over a collapsed-cliff
  crossing; 105229 The Curving Bridge: hedges for banisters, curving left and right, descending north).
- 2026-10-27, user: the three raised roads read as stone decks (11603 The North-South Road, 14323, 14330 on the Great
  South Road) "should become embankments then": ground built up under the road, not a bridge deck. Checked: no room
  below or down exit, no water named through them; the rooms beside say "a raised platform with small dikes under it to
  drain the water" (14322), "tiny dikes ... draining rainwater" (14343), "a bed of stone and earth ... several yards above
  the water" (14331): small drain culverts at most. The same causeway runs on in 11737, 14331, 14342 without a deck.
- History: deck width went 14.4 → 13 → 12 on the user's word (2026-09-30), banks raised under the deck's width.

## Handoff / resume

Updated: 2026-10-27 (CET)
Branch: claude/feat124-bridges (worktree .claude/worktrees/feat124-bridges); arch test worktree ~/mume/wt-feat124
Implemented:
- Step 1, the catalogue: `data/props/bridges.json` (144 deck rooms in 18 kinds, 67 named rooms off the deck), one
  `data/things/prop/bridge-*.json` per kind, `tests/test_bridge_catalogue.py`.
- Step 2, width: `RoomWays.DECK_WIDTH` 12 -> 6.4 -> 7 (the user: "I'd make it 7"; the bake's BRIDGE_HALF and ABUT_HALF 3.5, so the deck rests on its abutments; the
  banks' raise follows through MapElevation.ABUTMENT_HALF); piers, jetties, ship decks and ferries keep 12
  (ObjectBridges.WATERFRONT_WIDTH); the built width is on the view (WIDTH_META) and Walker.floor_rect() lays the people
  over it, a drawbridge's too. `tests/bridge_deck_crowd_smoke.gd`: player, two group players, a follower, ten mobs
  and a pile of items on five bridges (stone, plank, rope model, covered, drawbridge), behind and eyes: all on the
  deck, at least 0.8 in from its edge.
- Placeholders (the user, 2026-10-27): ObjectBridges.PLACEHOLDERS (trunk, web, stone_bare, stone_arch, stone_piers,
  viaduct, viaduct_ruined, stone_ruined, plank_ruined, elven), chosen by PropLooks.catalogue_look() from the catalogue
  where the words gave only a plain material; feet only at the deck's ends (nothing below MIDDLE_DEPTH 1.6 within
  MIDDLE_HALF 5.5 of the middle). Things decision "placeholder" (tools/thingsdb), `tools/things.py placeholders`
  lists the 11 to replace. `tests/bridge_placeholders_smoke.gd`; the crowd smoke checks seven stand-in bridges
  (five over a room below) are drawn by their stand-in with the middle and the room below clear.
- Embankments: the readings' bridge:stone dropped at 11603, 14323, 14330 (the user's decision).
- L turns (MAPEDIT.146): ways out on two sides that meet turn the deck at the middle (PropSlots.turn_slot(),
  ObjectBridges.build_turn()): 118677, 104258, 104262 and any such bridge; tested in both smokes, pictures taken.
- Room details: "Bridge kind" (the catalogue's reading) and "Bridge look" (built look, stand-in or not, width).
- Plank boards touch (the hairline gaps shimmered: "flickers" at 118677).
- In a bridge's room other props stand on the deck or are left out (PropSlots.on_deck()), seeded accents too.
- Embankments: heights_hand.json HS statements raise 11603, 11737, 14323, 14330, 14331, 14342 2.5 over the wet ground
  beside them; a trial bake (release.sh --out, --no-found) carries them and the 7-wide plates.
Next action: the real release (found pass 1 and 2 by the found.json writer, the bake's files committed), then longer
decks into the banks and arches by build.
Blockers / unverified: no pictures taken (only on request); the ground raised under the three embankments and their
drain culverts are not drawn; per-kind narrower floors only for trunk and web (3.2); Meshy/Tripo for the generation
briefs waits on the user's yes on list and price.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
