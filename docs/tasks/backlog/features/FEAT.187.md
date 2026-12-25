---
id: "FEAT.187"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.187 — Object verbs from MUME's help: put, drop, wear, eat, light, pour, give, pull/push and the rest, on things in the room and in the inventory (right-click menu, thing card)
## Goal and scope

The user, 2026-11-03: go over the MUME help files again, check all possible commands and see how we allow them to be applied in the game on objects; and in some places a door opens by pulling a lever or a plug. The audit of MUME's help files is docs/references/mume-object-commands-audit.md (100 commands: syntax, object kinds, restrictions, read or world-changing, and a per-kind mapping of the verbs to offer, NEW against existing in src/runtime/hud/subject_verbs.gd). Findings that matter: pull <lever> and push <stone> are the only documented lever verbs (no help for plugs, buttons, wheels, turn, lift, press); filling water is pour <source> <container>, fill is only for a lantern's oil; drink from a fountain is not documented (check in game); unlock also opens latches; hidden exits are search <dir> then open; knock. The ten most important verbs not offered yet: put, drop, wear/remove/wield/hold, eat/drink/quaff, pull/push, light/snuff, pour/empty/fill, give, enter/leave/board, search/knock.

## Acceptance

- Every verb of the audit's mapping that applies to a thing in the room or a carried item is offered on the thing card and in the right-click menu by kind, in order, each through the action model, none sent without a click.
- Verbs the help does not document (drink from a fountain, turn a wheel) are tried live once and recorded here with MUME's actual answer, or left out.

## Validation

A rule test per kind (the verbs offered), a live pass with Idwar on each new verb that is safe (never a fight).

## Levers: very important (the user, 2026-11-03)

Pull and push are often possible on an object, but the command that works differs from place to place ("pull lever", "push stone", maybe a chain, a crank, a plug): MUME's help documents only `pull` and `push` (pull.txt, push.txt, identical, "pul(l)", "pus(h)"). So a lever-like thing offers BOTH Pull and Push, and the client reads MUME's reply: what worked is remembered per object word and room (learned from the reply, never guessed), the other is greyed. The map holds nine lever lines in contents (bronze, huge, small of metal, dull metal, beside the southern door, silver, golden on a raised dais, in the north wall, beside the iron gate), about nine more in room descriptions (rooms 735, 736, 805 a handle, 878 a crank, 14194 a lever ...), one plug. A lever opens a door or a way: the room card must say so once learned ("the lever opens the north gate").

## Decisions (decided by Fable, 2026-11-12, user asleep)

Asked by the ThinkPad UI-9 worker; each one taken as given.

1. Empty on room containers: yes, last (after Get everything and the Gets), only for movable containers (the ones
   empty.txt names: sack, barrel, quiver, skin, and bag, cask, keg, pouch, backpack, basket); not corpses, not a fixed
   chest, sarcophagus, rack or table until tried live.
2. Put <carried item> in a room container: not on the card (a "first N carried items" list is arbitrary and lengthens
   every container card); the inventory's drag / Move to… is the way.
3. Corpse: Drag, then Bury, after Butcher. Burn left out (it destroys the equipment inside; one misclick is
   irreversible; may come back behind a confirm if the user asks). Hang, Decapitate, Drain, Scalp (race or place bound)
   left out.
4. A thing on the floor: Light and Snuff only for a known light source (the item's category, never its words). No Read
   on the floor ("you might have to hold it": Get, then Read from the inventory).
5. Drink at a water source (not in the help for a fountain): kept, as shipped; first on the morning live list.
6. Inventory "Give to…": left out on purpose; the figure dialog's Give covers it.
7. Menu length: no submenus. The right-click menu lists at most 3 Gets of a looked-into container (the card lists all);
   what changes the world for good (Drag, Bury, Empty) comes last, after a line in the menu and on a row of its own on
   the card.
8. (FEAT.189's ring, recorded there.)
9. Lever learning waits for the morning live try: Pull and Push both stay live, nothing greyed, no "opens the north
   gate" line, no "result unknown" words on screen.

## Built 2026-11-12 (branch feat/ui-package-9)

`SubjectVerbs`: `LATE` (drag, bury, empty, each marked `late`), `EMPTIES`, `LIGHTS` (Light, Snuff on a floor light by its
category, through `FixtureVerbs.of()`), `MENU_GETS`; `rows()` puts the late verbs on their own row. `ContainerView.menu_entries()`
keeps to the first 3 Gets and puts one line before the late verbs. Already there before: the inventory window's carried-item
verbs (wear, wield, hold, remove, drop, eat, taste, drink, sip, pour, read, recite, light, snuff, fill, open, close, lock,
unlock, empty, whet, consider), the door row (open, close, unlock, lock, bash, pick, knock), Give in the figure dialog,
fixtures (read a board, pull/push a lever, pray at an altar, drink and pour at water). Tests: fixture_verbs_smoke
`check_late()`, thing_card_smoke and containers_smoke corpse lists.

## Morning live try (the user, with Idwar; never a fight)

Not documented in the help, so tried once and MUME's answer recorded here, or the verb dropped:
- `drink fountain` / `drink well` at a water source; `pour <source> <skin>` (documented, unconfirmed live).
- `pull lever` and `push lever` on one known lever (rooms in the goal): both replies verbatim, so that what worked can be
  learnt per object word and room (the Levers section), and the lever's effect said on the room card.
- `empty` on a fixed chest (left out until then); `turn` on a wheel (not offered).
- The new verbs once each where safe: `drag corpse`, `bury corpse`, `empty sack`, `light torch` on the ground.

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-9 worker)
Implemented: the documented room verbs above; nothing sent without a click.
Next action: the morning live try; then lever learning from the replies.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `live` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 91cc1315b (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)
- its live check is still to do: landed on main: 91cc1315b (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-12: 91cc1315b (old history, came over with the import aed458f614 of 2026-12-01). What is left is the live try listed above, which needs the user's character. Open: an independent review and the named check (tests/fixture_verbs_smoke.gd).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
