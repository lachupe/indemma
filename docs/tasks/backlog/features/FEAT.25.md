---
id: "FEAT.25"
kind: "feature"
status: "done"
priority: "P2"
area: "interface/inventory"
legacy_id: "FEAT.25"
owner: "unassigned"
source: "User request and attached inventory reference, 2026-10-12"
closed: "2026-11-02"
---

# FEAT.25 Inventory redesign: anatomical equipment layout, shared hands and combat feedback

## Goal and scope

Redesign the inventory dialog around a slightly turned character figure and large,
anatomically placed item slots, following the user's reference below. Show the
equipment prominently and make the character's right and left hands unmistakable.
The sword should visibly belong to the character's right hand; distinguish character
left/right from screen left/right.

![User-supplied inventory layout reference](../evidence/FEAT.25/reference.png)

This is a feature request, not an implementation. Related remaining inventory
actions and replacement handling are tracked in [9.2](../../archive/imports-before-1012/features/9.2.md); earlier visual checks
are in [LEGACY-inventory](../../archive/imports-before-1012/features/LEGACY-inventory.md). Consult docs/inventory.md (archived, git tag docs-archive-d6)
and the [frontend protocol specification](../../../specs/mmapper_frontend_protocol_spec.md)
before implementation. New parsing belongs in MMapper, following its own instructions.

## Requested layout

- Use a slightly turned figure, with sword/staff and shield flanking the figure.
  Hand slots are the largest slots. Keep other slots generously sized, comparable
  to the screenshot, so the item artwork fills much of the display.
- Put chest armour and belt around their anatomical positions as in the reference;
  cloak at the upper left of the chest.
- Put two relatively small neck slots immediately below the helm. Together they
  should be about as wide as the chest slot.
- Put wristbands and rings below the arms. Show vambraces and gauntlets on different
  hands/arms so their item artwork is spread around the figure.
- Show back, across-back and backpack equipment behind the character, on the
  image's right side. Initial suggestion: backpack upper right, quiver one slot
  farther right. Later alternative: quiver lower left and backpack lower right.
  Retain both suggestions for layout exploration; final placement is open.
- Add a shoulder-positioned buckler slot, visually separate from the hand slots,
  while preserving its shared shield-equipment constraint (see below).
- Make greaves and boots large and place them on alternating sides of the legs.
- Put five comparatively large "on belt" item slots below the figure.

## Hand and shield mechanics to represent

These are the user's stated game mechanics; confirm exact command syntax and
server representations during implementation rather than deriving them from art.

- Wielded weapons, held objects and lights use the same two physical hand slots.
  Do not imply additional free "held" or "light" hands. A hand can hold an object
  or wield a weapon. The second hand may carry a magic staff, shield or light,
  subject to the actual game's rules.
- A weapon wielded two-handed occupies both hand slots; make that occupancy clear
  as one weapon using both hands. A one-handed weapon occupies one hand.
- Some weapons support both wielding modes, with different stats. Represent the
  current mode and its corresponding stats, and support choosing the mode.
  Verify commands against the user's powwow script: approximate examples supplied
  were `wield claymore two` for two-handed and `wield claymore` for one-handed.
  The spelling/syntax is a lead to check, not a confirmed command contract.
- A buckler can be worn with a one-handed or two-handed weapon, including when
  both hands are occupied by the weapon. It uses the shield equipment slot without
  consuming a hand; its shoulder placement is a visual representation.
- A shield and buckler are mutually exclusive. An equipped shield prevents wearing
  a buckler, and an equipped buckler prevents wearing a shield. The separate visual
  buckler slot must not suggest that both can be equipped simultaneously.

## Combat awareness and equipment errors

The player must notice being attacked/hit while the inventory dialog is open.
Explore log feedback, an avatar fighting-state indication, or room-info feedback.
The user's preferred direction is room info, where arrival updates already work:
for example, a prominent red "fighting YOU" line. Final presentation remains open;
combat feedback must be visible while interacting with the dialog.

Provide a visible way to show equipment-action failures in the dialog. Some items
cannot be worn/removed while fighting (the user cites shield removal), and racial
perks can permit exceptions. Full race-aware pre-validation is undecided, but
displaying the actual server refusal/error is required. Do not impose a universal
shield-removal prohibition that hides valid racial exceptions. Preserve confirmed
equipment state when an operation is rejected.

## Decisions with the user (2026-10-16)

Grilling round 1–2 (`/grill-with-docs`). Terms: CONTEXT.md "Equipment".

1. Scope: FEAT.25 in full, plus the missing actions of [9.2](../../archive/imports-before-1012/features/9.2.md), [FEAT.31](FEAT.31.md) (oil
   refills the lantern) and [FEAT.32](FEAT.32.md) (Sell/Value in shops), and the inventory as a tab
   of the one sheet (ux-design P7) so the larger doll has room.
2. Figure: the player's own 3D body, darkened, turned about 20°. Its height must fit the doll
   well for every race (troll to hobbit) — open detail.
3. Layout: the doll left (most of the width), carried list right, Room drawer kept. The doll is a
   module (Equipment doll) reused to show an examined player's or mob's equipment (FEAT.33).
   Equipment must stand out and look good; slots take most of the doll's space.
4. Combat: never interrupts the dialog (one must still get things from the backpack or pouch,
   drop, etc.). Being attacked is highlighted in the room info panel.
5. No pre-validation: send what the player asks; show MUME's Refusal (an elf subrace may be
   allowed what others are not).
6. Backpack/quiver placement: decided by looking at both (ask before opening anything on screen). Settled at the
   look (see "The user's look at step 2", item 21): the quiver on the left, the backpack at the same spot on the right.
7. Hands as proposed: two Hands, a two-handed wield fills both, shield on the left Hand, a
   buckler at the shoulder takes no Hand; marks are the character's right/left. Shield vs buckler
   is told from the item name and item database. The user checks it later.
8. Two-handed mode follows MUME: plain `wield X` wields one-handed where possible;
   `wield X t` wields two-handed when the player chooses that mode.
9. Occupied hand: send the commands; MUME complains, and those replies must be parsed (MMapper
   Refusal rows, from live lines; none captured yet).

Round 3 (2026-10-16):

10. Scale every race's figure to the same height in the doll; slots sit at body parts.
11. Large slots placed well on the figure. Largest: shield, weapon (Hands), body armour,
    helmet, vambraces (arms) and greaves (legs); the rest smaller. The figure wears the gear
    (as the world body does, 8.12); a thin condition bar only where MUME gave the condition;
    empty slots show a faint outline of what goes there. No rarity colours.
12. Examining another player or a mob opens a view-only doll window (FEAT.33) from the same
    module, with their race/sex where known, else the race's standard body.
13. No window covers the room info panel (standing decision, current-project-decisions.md).
    When fought, the attacker's line in room info turns red, stays at the top, and pulses at
    each new hit; nothing extra inside the dialog.
14. Two-handed mode: right-click "Wield two-handed" (`wield X t`) and a drop target spanning
    both Hands, offered only for weapons known to allow both modes; drag to one Hand = `wield X`.
15. A reply MMapper cannot read yet: show the game line that followed the command as is, and
    keep it in a list of lines to teach MMapper.
16. Order, each a fresh session landed in turn: (1) the three bugs below; (2) the doll module,
    Hands, sheet tab and combat highlight; (3) the actions — occupied-Hand replacement, give,
    quantity, Sell/Value first, then the rest of 9.2 and FEAT.31.

Bugs seen in the same look, to go as FIX records (not part of this feature):
the Room drawer's people get an item card (steward as "Miscellany"); `examine keyring` answered
`On your keyring with a set of lock picks (worn on wrist):` is not read as a listing;
`examine equipment.pouch` answered `In your sable pouch (worn on belt):` never fills the
"Sable" tab. Small layout: clipped search placeholder, the card over the "Mob" badge, slot names.

## Step 3 decisions (2026-10-17, feature discussion)

The user: "go on with feat 25, feat 32 and feat 31". Step 3 (decision 16) is built now, with FEAT.31 and FEAT.32 as
already decided in their records (2026-10-15 answers).

29. Occupied Hand: "just wield new-item or wield new-item T for two handed, check help file for wield command". A drag
    onto a full Hand sends only `wield <new>` (no remove first); MUME decides and its reply is shown (decision 9, 15).
    Two-handed: MUME's help (/home/db/mume/mume-help/wield.txt) gives `wield claymore 2` for two-handed mode and
    `wield 2` / `wield 1` to change the grip of the wielded weapon; the client sends `wield X t` today. Use the help
    file's form unless a live log shows `t` accepted; record which in docs/inventory.md.
30. Quantity: a plain drag (drop, give, sell, put) moves the whole stack; **Shift+drag** asks the amount in a small
    field (a number, Enter; Esc cancels). Menu entries act on one item, as today, unless the worker finds a menu "...all"
    already present.
31. (Proposed in the discussion, not yet confirmed by the user.) Give from the inventory reuses FEAT.58's give mode (Inventory.enter_give()); dropping an item on a figure in the
    world or on its room-info row starts the same give (`give <item> <name>`).
    Step 3 (2026-10-17) built only what falls out of FEAT.58's give mode: a click gives a stack whole, Shift+click asks
    how many (decision 30). No drop target on a figure in the world or its room-info row was added; that waits for the
    user's yes.

## Acceptance

- Layout review against the attached reference confirms the slight turn, clear
  character handedness, large item artwork, anatomical placements, two neck slots,
  shoulder buckler representation and five on-belt slots.
- Final backpack/quiver placement is recorded after reviewing both suggestions.
- Confirmed equipment examples cover one-handed weapon plus shield, held object,
  second-hand staff/light, a two-handed weapon, mode-dependent weapon stats,
  two-handed weapon plus buckler, and refusal of shield/buckler coexistence.
- Held/light equipment never appears to provide extra hands; a two-handed weapon
  visibly reserves both hand slots and a buckler does not reserve a hand.
- Incoming attacks/hits remain noticeable with the dialog open, and rejected
  equipment operations show a readable error without falsely changing equipment.
- Confirm combat restrictions and racial exceptions with actual game evidence;
  decide whether to add pre-validation separately from required error feedback.

## Validation and handoff

Recorded 2026-10-12 (Europe/Berlin). Request-only change; no gameplay code changed.
Branch/worktree: `codex/inventory-redesign-request`,
`/home/db/mume/storage/inventory-redesign-request`.

Filed as FEAT.24 on its branch; renumbered FEAT.25 at integration (2026-10-12),
since main had meanwhile given FEAT.24 to the ground-item study. Preserve this ID.

For this record: run `python3 tools/task_index.py rebuild`,
`python3 tools/task_index.py check`, `git diff --check` and the docs-only quick gate.
Recording validation: indexes current, links resolve, reference matches the attachment,
and `quick_gate.sh --base=300ff41c` passed (54 Python tests; no engine checks selected).
Gate log: `/tmp/mume3d-gate-2489948/python.log`.
For future implementation: focused inventory/model/command checks and the quick
gate; visual review and live game confirmation remain necessary for acceptance.

Next action: implement this request when scheduled, checking powwow commands and
server equipment evidence first. Layout alternatives and combat presentation are
design choices, not blockers to recording the request.

## Bugs seen in the same look

Filed as fixes, step 1 of this feature's order (2026-10-16): [FIX.222](../fixes/FIX.222.md)
the Room drawer's people get the figure card, beside the row; [FIX.220](../fixes/FIX.220.md)
the keyring's `On your keyring with … (worn on wrist):` listing is read;
[FIX.221](../fixes/FIX.221.md) the sable pouch's listing reaches its tab, titled "Sable pouch".

## Handoff: step 2 (2026-10-16)

Branch `claude/feat-25-doll` (worktree `/home/db/mume/mume3d-doll`), from origin/main `0fddad3cb`. Step 2 of
decision 16: the doll module, the Hands, the sheet tab and the combat highlight. Step 3 (occupied-Hand replacement,
give, quantity, Sell/Value, the rest of 9.2, FEAT.31/32) is not started.

What was built:

- **Equipment doll** (`src/runtime/hud/equipment_doll.gd`, `EquipmentDoll`), a module with `attach(window, view_only)`: the
  player's own body (the profile's model, else the race's first body; `Inventory.body_model()`) on its own stage,
  darkened, turned 0.35 rad (about 20°), drawn at `FIGURE_HEIGHT` 1.8 for every race (decision 10), dressed through
  `RoomOccupantsBodies.player_gear()`, now shared with the world body (8.12). Slots at the body parts in one design
  space that scales; Hands, helmet, body, vambraces, greaves largest (decision 11); condition bar only where MUME gave
  one (`ItemSlot.condition_share()`: three bands of MUME's words); faint outline in empty slots; no rarity colours.
  View only (`attach(null, true)`) takes no drag or drop, for FEAT.33.
- **Hands** (decision 7; `EquipmentDoll.arrange()`): weapon in the right Hand, a two-handed wield both (the left
  `shared`, drawn fainter, joined by a line); a shield on the left; a buckler (label "worn on forearm", the name
  buckler/targe, or the item stats' type) in its own shoulder cell, no Hand; held things and lights the first free
  Hand; anything left over in the row beside the doll, never a third hand. Marks R/L.
- **Commands** (decisions 8, 14): a Hand → `wield X` / `wear X shield` / `hold X` by the item's category
  (`InventoryModel.hand_slot()`); the buckler cell → `wear X shield`; the "Both hands" band over the Hands, shown
  only while dragging a weapon whose MumeDB identify/consider says "either one- or two-handed"
  (`EquipmentDoll.allows_both_modes()`), and the right-click "Wield two-handed" for the same → `wield X t`.
  `apply_event()` marks a `place` "two-handed" wield `twoHanded`.
- **No pre-validation, Refusals shown** (decisions 5, 9, 15): unchanged path for refusals (MUME's line in the status);
  an `unknown` outcome of a move with game lines is shown as the last line and kept in `Inventory.unread_lines` and
  `user://unread_item_lines.txt` (command TAB line).
- **The one sheet** (ux-design P7): `src/runtime/hud/sheet_host.gd` (`SheetHost`), `Hud.add_sheet_page()`; the character
  sheet ("Character") and the inventory ("Inventory") are its tabs. `Hud.sheet_region()` keeps it right of the room
  info panel and of open left panels, above the log where it fits, else beside the log; left of the minimap where it
  fits. The old centred popup for these two windows is gone.
- **Combat** (decisions 4, 13): `InfoBar` puts whoever fights the player at the top of the room's people, the whole
  line in the danger colour; a `MMapper.Combat.Event` blow that hit "you" (not an `attempt`) pulses that row
  (`InfoBar.note_hit()`, `RoomList.pulse()`). The inventory sends the player's moves in a fight (`may_send()`); only
  its own reads wait (`may_speak()`).
- **Backpack/quiver** (decision 6): both layouts, `EquipmentDoll.PACK_UPPER` (default) and `PACK_LOWER`, switched by
  Character › "Inventory: pack and quiver below", remembered in `user://inventory_ui.cfg`.

In MMapper nothing is needed for this step. It already tracks `wield` with any argument as an item command, reads "as
two-handed weapon" (`place` two-handed, `twoHanded`), the `two-hands` and `hands-full` refusals, and maps "worn on
forearm" to the shield slot with its label kept.

Validation: `tests/equipment_doll_smoke.gd` (new, fast, no map: slots, sizes, no overlaps in both pack layouts, Hands
rules, the commands, both-modes offer and menu, two-handed reply, view only, the figure's height for a troll and a
hobbit body, the sheet's tabs and region, the attacker's row order/colour/pulse, unread lines);
`inventory_visual_smoke` (its tab-drop check scrolled the clipped tab bar back; it failed the same way on main
before this branch), `inventory_model_smoke`, `inventory_operations_smoke`, `inventory_smoke` and
`character_sheet_smoke` (map) updated for the sheet and the Hands; quick gate in the hand-over message.

Unverified: everything on the screen (no capture taken: the user's look) and live (MUME may be down): see
docs/revision.md "Added by FEAT.25 step 2". The figure's dressing is the world body's (weapon, shield, offhand);
armour pieces are not drawn on the figure, as on the world body.

## The user's look at step 2 (2026-10-16)

From the user's screenshot of the landed doll (Halls of Awaiting, a steel claymore and a carved oak staff carried):

17. It did not fit: the sheet ran past the right edge of the screen; "we need a bit more space".
18. The weapon may take twice as much room vertically (the Hands twice as tall as wide).
19. Greaves and boots line up under the breastplate: one vertical column of helm, breastplate, greaves, boots.
20. The buckler and the cloak are level with each other.
21. Decision 6 settled: the quiver on the left side, the backpack at the same spot on the right.
22. The helm a bit bigger, and the highest item of the doll.
23. In a two-handed wield the second (left) Hand's copy of the weapon is greyed out more.
24. A new wish, filed as [FEAT.56](FEAT.56.md): examining lock picks on pointing at them, since their upgrades differ
    widely between sets.

### Handoff: the look's fixes (2026-10-16)

Branch `claude/feat-25-doll-look` (worktree `/home/db/mume/mume3d-doll2`), from origin/main `a272634d5`.

- Fit: the carried list's least width 460 to 340, its option buttons as wide as their choice, the container note
  clipped: the window's least width 881 to 718 logical px. The sheet now fills the region beside the room panel
  (`SheetHost.place_in()`), and the doll takes 2.2 parts of the width to the list's 1, so it grows with the window.
- Layout (`EquipmentDoll.CELLS`, DESIGN 520 x 680): the middle column helm (92, highest), breastplate, belt, greaves,
  boots; cloak and buckler at one height; quiver left, backpack right at one height under the helm's top; the Hands
  96 x 192 (`HAND_TALL`). The two pack layouts and their menu check are gone.
- A weapon's picture in a Hand is turned 45 degrees to stand upright (`upright_angle()`: which diagonal holds the
  picture's opaque pixels; neither, flat); the second Hand of a two-handed wield is drawn grey at 30%.
- tests/equipment_doll_smoke.gd checks the column, the order top to bottom, the helm highest and larger, cloak and
  buckler level, quiver and backpack, the Hands' shape, the upright turn both ways, the sheet filling its region.

Unverified: the look on the screen again (no capture taken).

### The second look (2026-10-16)

25. "Space below the doll may be still used": the window's body did not take the sheet's height, so the doll never
    grew into it. Now it does, and `InventoryWindow.fit_doll()` gives the doll as much width as its height can use
    (only the columns' stretch ratio changes, down to the list's least width), so the doll fills the sheet.
26. "Drag and drop does not recognize item class and slots for it": a drag lit every slot. It now lights only the
    slots the item is made for (`InventoryWindow.hints()`: the classifier's slot; a weapon the Hands, a shield the
    left Hand, a buckler the shoulder); every slot still takes the drop and sends the command, MUME decides.
27. "Breastplate should be bigger": 104 in the design, the largest of the middle column (the helm 92, still highest).
28. "The char is not turned 25 degree to the left": it was 20 degrees the other way, hard to see darkened; now
    `FIGURE_TURN` -0.436 rad, 25 degrees to the viewer's left.

Branch `claude/feat-25-doll-height` (worktree `/home/db/mume/mume3d-doll3`), from origin/main `ac77275f7`.
Unverified: the look on the screen.


## Handoff: step 3 (2026-10-17)

Branch `feat25-step3-actions-2026-10-17` (worktree `/home/db/mume/mume3d-feat25s3`), cut from origin/main `dfb99a22c` with
origin/feat-discussion-2026-10-17 `59ee4f9e2` merged. With [FEAT.31](FEAT.31.md) and [FEAT.32](FEAT.32.md) (decision 1)
and the rest of [9.2](../../archive/imports-before-1012/features/9.2.md)'s missing actions. MMapper branch `db/quiet-value-2026-10-17` (from
db/frontend-protocol-impl `80a568d3`).

Built (decisions 29-31):

- **A full Hand** (29): a drop onto a Hand that holds something sends only `wield <new>` (it already did; now checked).
  **Two-handed** is MUME's help's form (`/home/db/mume/mume-help/wield.txt`): the Both hands band and Wield
  two-handed send `wield <item> 2` (`InventoryModel.wear_command()`), no longer `wield <item> t`; no saved log shows
  `t` accepted (searched mume-logs and the captures: only a typed `wield staff two` and a group tell). The wielded
  weapon's menu, for a weapon known to allow both modes, has Grip with both hands / Grip with one hand: `wield 2` /
  `wield 1` (`Inventory.grip()`). Recorded in docs/inventory.md, "Moving things"; CONTEXT.md "Two-handed wield".
- **Quantity** (30): a plain drag of a row of more than one (MUME's grouped row, or the Stacked view's row of
  several) moves the whole stack when it is dropped, put, got, picked up, given or sold: one command per copy, since
  MUME counts only coins, each copy named by its own row's place from the last row to the first
  (`Inventory.commands_for()`, `copies()`; `perform_all()`, confirmed step by step where the bridge confirms).
  **Shift+drag** asks how many in a small field under the window (`InventoryWindow.ask_amount()`: a number 1..N and
  Enter; Escape or a wrong number sends nothing). Wear, wield and remove stay one thing; menu entries one item (no
  "...all" entry existed).
- **Give** (31, a proposal): only FEAT.58's give mode: a click gives a stack whole, Shift+click asks. No world drop
  target.
- **The rest of 9.2's actions**: Pour out (`pour <vessel> out`), Recite on oneself (`recite <scroll>`), Empty
  (`empty <container>`), Whet the wielded weapon (`whet`, on the wielded weapon or a whetstone). MMapper tracks
  `empty`, `recite`, `whet` from itemCommands 7 (its branch); before that the three are greyed. Recite/Use with a
  chosen target, Boil, Mend/Resize from the inventory remain open (docs/inventory.md, "Open work").

No window over the room info panel (the amount field and the Sell target are inside the sheet; the lantern chooser is
a small menu at the pointer), no new key (Shift is a modifier of the drag), no pre-validation.

Validation: `tests/inventory_actions_smoke.gd` (new, fast tier, no map: 56 checks: the Hands and grip, stacks and the
amount field, confirmed steps, give mode, the oil flask and the lantern chooser, Offer and Sell in and out of a shop,
the shop window's Offer, Pour out/Recite/Empty/Whet and their version gate); `equipment_doll_smoke` (117; `wield
claymore 2`), `shop_window_smoke` (217) and `trade_windows_smoke` (114) updated for Offer, `inventory_smoke` (map, 264:
the dozen flasks out of the backpack are now twelve gets). `tools/quick_gate.sh --map=/home/db/mume/adra.xml
inventory_smoke inventory_model_smoke inventory_operations_smoke inventory_visual_smoke lockpick_examine_smoke
item_classifier_smoke`: PASSED, 13 of 13 tests and 6 Python modules, 278 s (/tmp/mume3d-gate-1727191). MMapper: TestTradeLines 30/30, TestItemLines 22/22, TestFrontend (itemCommands 7).

Live checks for the user (docs/revision.md, "Added by FEAT.25 step 3"): **the two-handed form** (`wield X 2`, `wield
2`, `wield 1`) and MUME's replies; **a fill reply** (FEAT.31); **a value reply** (FEAT.32); a stack moved whole and by
Shift; Pour out, Recite, Empty, Whet once each. Unverified: everything on the screen and live.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
