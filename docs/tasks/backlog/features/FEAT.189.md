---
id: "FEAT.189"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.189 — Fixture props are actionable on arrival: a click on a chest, rack, well, fountain, lever or board prop opens its card with its verbs
## Goal and scope

The user, 2026-11-03: containers (chests, sarcophagi, racks) are opened, closed, locked, unlocked, picked and emptied in the room, and water sources (barrels, fountains, wells, springs) are drunk from and poured into a carried drink container: render them as props, but make them actionable on arrival in the room. The thing card already offers these verbs for the objects of the room card (FixtureVerbs, FIX.349); the props (the bake's chests, wells, fountains, racks) are drawn, but a click on one does nothing: the prop and the room-contents object it stands for are not tied together.

## Acceptance

- Clicking a prop that stands for a room-contents object (a chest, a rack, a sarcophagus, a well, a fountain, a barrel, a lever, a board) opens that object's card with its verbs, as the room card's row does, without looking first.
- The tie is made at arrival from the room's contents lines and the baked props of the same kind (the bake's `rule: contents` evidence names the line), not by names in the click code.
- A skeleton or another takable thing that is also drawn (data/items/room_objects.json also_props) stays lootable.

## Validation

A rule test of the tie and the pick order; a live look at the Crown of Arnor Inn (board, fireplace) and a room with a well.

## Levers: very important (the user, 2026-11-03)

Pull and push are often possible on an object, but the command that works differs from place to place ("pull lever", "push stone", maybe a chain, a crank, a plug): MUME's help documents only `pull` and `push` (pull.txt, push.txt, identical, "pul(l)", "pus(h)"). So a lever-like thing offers BOTH Pull and Push, and the client reads MUME's reply: what worked is remembered per object word and room (learned from the reply, never guessed), the other is greyed. The map holds nine lever lines in contents (bronze, huge, small of metal, dull metal, beside the southern door, silver, golden on a raised dais, in the north wall, beside the iron gate), about nine more in room descriptions (rooms 735, 736, 805 a handle, 878 a crank, 14194 a lever ...), one plug. A lever opens a door or a way: the room card must say so once learned ("the lever opens the north gate").

## Decision (decided by Fable, 2026-11-12, user asleep)

A tied fixture gets the same warm floor ring as a container, one style (a fainter variant would be a code to learn with
no words to explain it); only fixtures with something to do are tied (an inert one, snow or a statue, is not; nor a
chessboard or a fireplace, whose kinds have no verb).

## Built 2026-11-12 (branch feat/ui-package-9)

`FixtureTies` (src/runtime/features/fixture_ties.gd): when MMapper lists the body's room, `ContainerView.refresh()` ties
each listed object that `FixedObjects` calls fixed and not inert (not a container) to the prop whose evidence is its
line, in any of the three forms the props layers write: RoomProps' contents source (the line normalized), the bake's fill
(`rule: contents`, "contents: <line>") and a place reading (`reading: well "A circular stone well has" ...`, its quote of
the line's first words; at Khazad-dum Barazinkheled, room 20, the well and the board are readings). `matching_prop()`
moved there from ContainerView, so a container drawn by a reading is now matched too (before: only "contents: " +
normalized line, a form no layer writes, so no container prop was ever matched). The record
joins ContainerView's (`fixture` true): picked like a container (`index_at()`, so `CommandRunner.thing_at()` and
`ThingCard.container_at()` give the left click its card through `ThingCard.thing_verbs()` = FixtureVerbs), ringed, placed
for the card; the right-click menu lists the card's verbs (`FixtureTies.menu_entries()`, a typing-only verb off) and a press
goes through `ThingCard.take_thing()`. No kind's name is read in click code. A takable thing also drawn (also_props, a
skeleton) is not fixed, so it stays loot. The click order is unchanged (FIX.347's own-figure rule lands with
fix/ui-package-5 and does not touch this). Test: fixture_verbs_smoke `check_ties()`. Pictures:
`tools/thing_card_capture.gd --mode=fixtures` (storage-notes/ui-package-9-2026-11-12).

## Morning live check

The Crown of Arnor Inn (board, fireplace: the board's card; the fireplace is inert, no card) and a room with a well:
click the prop on arrival, without looking first.

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-9 worker)
Implemented: the tie, pick, ring and menu above.
Next action: the morning live check.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `live` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: d79c7d9c9 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)
- its live check is still to do: landed on main: d79c7d9c9 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-12: d79c7d9c9 (old history, came over with the import aed458f614 of 2026-12-01). What is left is the live check listed above, which needs the user's character. Open: an independent review and the named check (tests/fixture_verbs_smoke.gd).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
