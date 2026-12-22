---
id: "FEAT.58"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.58"
owner: "unassigned"
closed: "2026-12-17"
---

# FEAT.58 — Details dialog: right-click a figure to examine it, with health, equipment stats, peek and actions

## Check 2026-11-12 (ThinkPad UI-9 worker): everything is built; only the user's look on screen is left

The 2026-10-29 triage below was stale. The consider parser is on MMapper's integration branch `mume3d` (already landed),
in three commits: "MMapper.Char.Consider: MUME's verdict on consider (Indemma FEAT.58)" (`src/parser/CharConsider.cpp`,
TestFrontend `charConsiderTest`), "read MUME's level sentence and wrapped advice (Indemma FIX.235)" and "Session.State
packages lists Char.Consider; golden frame for it (ARCH.8 part 2, slice 4)". The client reads only `MMapper.Char.Consider`
(`ExaminePopup.on_package()` -> `on_consider()`); `consider_stub()` is gone, no terminal text is read for the verdict
(examine_popup_smoke, protocol_frames_smoke). Steps 1-3 (dialog, health, equipment with item cards, peek, actions,
Consider button, Give mode, mouse bindings, Doll button, mounts) are on main. Nothing left to build.

Left for the user (morning, live with Idwar): right-click a mob, press Consider, and look at the verdict under the
health; the Doll button on a figure (size, a horse's body in the doll's stage); lead/ride on a mount.

## Triage 2026-10-29 (stale, see the check above)

Reopened 2026-10-29, re-scoped. The user, 2026-10-29, on the MMapper work this record reports as built: "no commits anywhere lying around". It exists in no MMapper ref (audit TR-6/C2-7: the commit is not a valid object, the branch is gone, `git log --all -S` finds nothing). Built and on main (the client): the details dialog, steps 1-3 (examine, health, equipment with item cards, peek, actions, Give mode, mouse bindings, the doll, mounts). Left: the MMapper consider parser (`src/parser/CharConsider.cpp`, `MMapper.Char.Consider`, TestFrontend `charConsiderTest`; branch claude/feat-58-consider, gone), so `ExaminePopup.consider_stub()` is what reads Consider today; then the look on screen.

## Goal and scope

The user, 2026-10-17 (UI topics round): "combine examine, equipment view, description and possible actions with
todays right click menu, i.e. when right clicked, execute examine, show this mobs health, description, equipment
(btw, with stats in tooltip!) and place possible actions on the right side. Btw, if you prac steal, you can peek in
inventory of mobs. it shows up as last few lines down below." Design only for now; no worker until the user says so.

Name: the details dialog (`examine_dialog` / `details_dialog` as the bound command).

Today (study 2026-10-17): right-click on a figure opens the room menu with SubjectVerbs.figure()/keeper() verbs
(src/runtime/app/room_menu.gd add_figure_items, src/runtime/hud/subject_verbs.gd); Examine opens ExaminePopup (src/runtime/hud/examine_popup.gd:
desc line, one condition line parsed from the reply, Char.Equipment rows without stats); MMapper already parses peek
(MMapper/src/parser/ItemLines.cpp, Char.Inventory peek:true) but CharItems.show_peek (src/runtime/session/char_items.gd) is an
empty stub; consider is parsed nowhere; per-figure health exists only for the prompt's opponent (CharVitals).

## Decisions with the user (2026-10-17)

1. Mouse buttons on a figure run bindings, like keys: as shipped left button = set target (`target`), right button =
   `examine_dialog`. Both rebindable (#bind).
2. `examine_dialog` always sends `examine <figure>`, mobs and players alike (the user chose "Always examine" knowing
   MUME shows the target "X looks at you").
3. The dialog opens at a fixed spot beside the room info panel, never over it (like the character sheet,
   Hud.dialog_region()); one dialog, reused when another figure is right-clicked; Esc or x closes it (DialogStack).
4. Left side: name, short line, known stats from data/mobs/mobs.json; the examine condition line as a word plus a
   health bar; the description; the equipment, each row with the inventory's item stat tooltip (ItemTooltip/ItemStats);
   the peek lines at the bottom when MMapper reports a peek (fill CharItems.show_peek).
5. Right side, actions: keeper role verbs first (Trade, Practise, Rent); Consider as a BUTTON only (not sent
   automatically), its verdict shown on the dialog (needs a new MMapper consider parser and package); Ask (fills the
   command line); Give; Follow/Protect; Tell/Say; the friend / do-not-anger marks.
6. Give opens the inventory window in give mode, titled "Give to <name>": clicking an item sends
   `give <item> <name>`, coins ask for an amount; Esc or a second click leaves give mode.
7. It replaces the figure section of the room menu and the separate ExaminePopup.

8. (2026-10-17, after testing in main) Silhouette: "Add a button to see as a doll". The equipment list stays the
   default; a button switches it to the figure's doll with the equipment drawn on (the inventory's equipment doll,
   read-only, FEAT.33's view-only doll), the same item card on hover; the button again goes back to the list.

9. (2026-10-17) "Additional action on some mobs is needed, mounts -> lead, ride." On a mount the action column has
   Lead (`lead <mount>`) and Ride (`ride <mount>`), after the keeper verbs. A mount is known from the mob database's
   flag `mount` (data/mobs/mobs.json; only 3 mobs carry it on 2026-10-17, so the flag needs filling: horses, ponies,
   ...) or from MUME's own lines once MMapper reports them; no guessing from the name in the client.

## Open questions

- None left from the design. Other actions the user named as possible: rent, trade, prac (already keeper verbs),
  "con (consider!)" (decided: button). Steal itself is not offered.

## Check by the user (2026-10-17)

"Works in general". Defects filed: FIX.234 (equipment hover card shows no stats; one item card everywhere), FIX.235
(Consider does not read MUME's level-gap reply), FIX.236 (dialog too small, only 2-3 equipment rows fit), FIX.237 (its examine reply fills the Log), FIX.239 (right-click
fails in Room view; the room info panel's figure rows must click as the world does). Remaining
feature work: decision 8 (doll button), best built with FIX.236 and FEAT.33.

## Acceptance

- Right-click on a mob or player sends one examine and opens the details dialog beside the room panel; another
  right-click reuses it; nothing covers the room panel.
- Equipment rows show the item stat tooltip; peek lines appear when a peek arrives; Consider's verdict appears after
  the button.
- Give mode sends `give <item> <name>` and asks an amount for coins.
- The room menu no longer carries the figure verbs; the mouse buttons follow the bindings.

## Validation

A new details_dialog_smoke (examine reply, equipment package, peek package, consider package, give mode), plus
room_menu / input_routing / inventory smokes touched; MMapper unit test for the consider parser.

## Handoff

Step 1 done on branch `claude/feat-58-details` (2026-10-17). ExaminePopup (src/runtime/hud/examine_popup.gd) is now the details dialog:
right-click on a figure (RoomMenu.show_room_context -> ThingCard.examine_dialog) sends the player's own `examine` and
opens it at once at Hud.dialog_region() (beside the room panel, one dialog reused, Esc/x via DialogStack; no timer, no
click-away). Left: name, line, condition word + muted health bar (ExaminePopup.CONDITIONS), description from the reply,
equipment rows with the item hover card (ItemTooltip), peek lines (MMapper.Char.Inventory peek:true; CharItems.show_peek
now stores `peeks` and emits `peeked`). Right: figure verbs as buttons (take_figure), without Examine. Where the model
refuses the examine (observing) the dialog still opens with buttons off. The room menu no longer has figure items (its
FIGURE_*/MARK_* ids are gone); thing_card_smoke / keeper_card_smoke read the dialog's buttons where they read that menu.

Step 2 done on branch `claude/feat-58-step2` (2026-10-17), with MMapper branch `claude/feat-58-consider`:
- Consider: a button of the action column (never automatic) sends `consider <figure>`; MMapper reads the reply line
  (`src/parser/CharConsider.cpp`, `MMapper.Char.Consider {verdict, grade, text, target}`, spec section added, TestFrontend
  `charConsiderTest`). The dialog shows the verdict under the health (`ExaminePopup.on_consider()`). Until MMapper is
  rebuilt `ExaminePopup.consider_stub()` (labelled) matches the same lines from `MMapper.Terminal.Output` while a Consider
  waits. Only "The perfect match!" and "You would need some luck!" are in the user's logs; the other rungs are the Diku
  ladder, unseen live. Column order: keeper verbs, Consider, Ask, Give, Say/Tell, Follow/Protect, marks.
- Give: button opens the inventory in give mode (`Inventory.enter_give(id)`, window title "Give to <name>", a strip with
  the coin kinds the character has); a click on a carried item sends `give <item> <name>`, a coin kind asks an amount and
  sends `give <n> <coin> <name>`. Escape (the window joins DialogStack while in give mode) or the Give button again
  leaves it; closing the window ends it. Worn items cannot be given, right-click does nothing in give mode.
- Mouse buttons as bindings: shipped `play:Right on mob` / `Right on player` = `#examine_dialog $mob|$player` (new Client
  command), Left on mob/player = target as before. The shipped Right binding runs when the button is let go
  (`CommandRunner.right_click()`, from `RoomMenu.show_room_context()`), so holding it on a figure still orbits; a Right
  binding of the player's own runs at the press (as any rebound Right did). Unbinding Right on mob/player falls back to
  the room menu. Shown in the Keys and aliases window like other defaults.
- Stats: the mob database's hover-card lines (`HoverCard.describe()` less its name line) under the figure's line.
Tests: examine_popup_smoke (consider, stub, stats, give, mouse bindings), inventory_smoke (give mode),
input_routing_smoke (shipped mouse bindings). Still open: the silhouette question.

Step 3 (decisions 8 and 9) done on branch `feat58-doll-mounts-2026-10-17` (2026-10-17), cut from origin/main ea1ba36f9
(FIX.234-241 already landed) with origin/feat-discussion-2026-10-17 merged:
- Decision 8: over the equipment list a row "<Owner> is using:" with a bare **Doll** button (`ExaminePopup.gear_head`,
  `doll_button`). Pressed, the list gives way to the inventory's EquipmentDoll made view only (`attach(null, true)`:
  no drag, no drop, no menu, no focus), made once and reused, its body the model the world draws the figure with
  (`RoomOccupants.appearance_for()`), the items in their slots by `EquipmentDoll.arrange()` and the same item card on
  hover (`EquipmentDoll.tooltip_for()` = ItemTooltip.for_item(), FIX.234). What no slot takes (`arrangement.other`) stays
  listed under the doll. The button then reads **List** and goes back. The doll is as tall as its shape at the dialog's
  width, or what the full dialog region leaves (at least 240 px). The same figure examined again keeps the doll; a new
  figure opens on the list (the default).
- Decision 9: `mount` is a sixth field of tools/mob_sides.py (`sources.sides.mount` = "flags" from the mobs.yml flag, or
  "hand" from a line in data/mobs/sides_hand.json with its evidence note; no word rule may set it). Hand lines for pony,
  dales-pony, horse, docile horse, trained horse, sturdy pack horse, mountain mule, brown donkey; with the three flagged
  (pack horse, large warhorse, horse of the Rohirrim) 11 mounts. Left out on purpose: wild mare, wild stallion, large
  wild horse, young colt/filly/hinny (nothing says they can be ridden). `MobDatabase.is_mount()` reads the file only;
  `ThingCard.figure_verbs()` puts `SubjectVerbs.mount()` (Lead `lead <word>`, Ride `ride <word>`, off while observing
  or with no sure word) after the keeper verbs, so the dialog's column and the figure's card both carry them.
- Tests: examine_popup_smoke (doll toggle, slots, item card, no drag/focus, region; mount column order, `ride pony`,
  keeper-then-mount order, a wolf without), tests/test_mob_sides.py (mount only from the flag or a hand line; the
  obvious mounts in the shipped file).
- Not verified: the doll's look in the dialog on screen (size, the figure's body for creatures such as a horse model in
  the doll's stage), and MUME's replies to lead/ride (MMapper reads none of them; nothing in the client depends on them).


## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 9c7daf50f (2026-10-17) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Closed (2026-12-17)

Acceptance met in landed code: steps 1-3 (dialog, health, equipment cards, peek, Consider via MMapper.Char.Consider, Give mode, mouse bindings, Doll button, mounts) are on main (src/runtime/hud/examine_popup.gd, tests/examine_popup_smoke.gd); the consider parser is on MMapper branch mume3d (check 2026-11-12). The user, 2026-10-17: "Works in general"; its defects FIX.234-241 landed. The user's look at the doll on screen was never recorded; no broken verdict stands.
