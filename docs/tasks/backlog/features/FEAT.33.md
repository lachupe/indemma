---
id: "FEAT.33"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.33"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.33 — Examine another player from the figure menu: a view-only short equipment window
## Goal and scope

The user (TODO list, 2026-10-14): "Examining other player should be possible (action in menu), which should show
short version of the equipment dialog, only view"

The figure menu already has Examine for players and creatures; it sends `examine <exact target>` visibly. MUME's
reply to examining a player includes "<Name> is using:" and the worn list, which MMapper already turns into
`MMapper.Char.Equipment {"owner":"<Name>", "items":[...]}` (e.g. Melrandir, 21 items,
`captures/live/all-2026-10-14-230826.log` line 7641). The client stores it and drops it:

- Menu and verbs: `src/runtime/hud/subject_verbs.gd:105-138` (`figure()`, Examine at :116), `src/runtime/app/room_menu.gd:40-74`,
  `src/runtime/hud/thing_card.gd:227-239` and `:254-286`.
- Data: `src/runtime/session/char_items.gd:118-129` (`on_equipment` keeps owners other than "you" in `others`, up to 16, :59,
  :73; emits `others_equipment`, :48-50) and the empty stub `show_others_equipment()` :215-218. Nothing subscribes to
  `others_equipment`.
- View to reuse in a read-only form: `src/runtime/hud/inventory_window.gd` (paper doll `BODY_CELLS` :22-34,
  `build_doll_side` :200, `add_equipment_cell`/`new_equipment_cell` :246-251, `refresh_equipment` :434, `slot_cell`
  :735), `src/runtime/hud/paperdoll.gd`, `src/runtime/hud/item_slot.gd`, `src/runtime/hud/item_tooltip.gd`. Drag-to-command and item actions
  must be off in the view.

Proposed shape (no new keys): when the reply to an Examine of a player (or any figure; to be asked) carries
`Char.Equipment` with that owner, open a small view-only window "<Name>'s equipment": the doll's slots with the item
names and conditions, item hover cards as in the own inventory, a close button and Escape. No actions, no drag.

Questions for the user: open the window automatically on every Examine of a player, or only from a separate menu
entry "Look at equipment" (which sends the same examine)? Also for creatures (the ranger's "is using" block), or
players only?

## Acceptance

- Examine on a player from the figure menu shows the window with exactly the items MUME listed, in their slots.
- The window offers no item actions and does not change the own inventory/equipment.
- The examine reply's text also stays in the log (see FIX.189).

## Validation

- A mapless smoke feeding the captured Melrandir `MMapper.Char.Equipment` (owner set) asserts the view's slots and
  that the own `CharItems.equipment` is unchanged. `tools/quick_gate.sh <that smoke>`.
- Live (user): examine a player in Fornost.

## Decisions and evidence

- Investigation 2026-10-14 (records/user-todo-1014), from code and the user's capture.
- Related: FIX.189 (the same examine reply's lines missing from the log), 10.5 (others' gear and the mob panel;
  the `show_others_equipment()` stub), 8.12, 9.9 (figure verbs), FEAT.25 (inventory redesign).

### User answer, 2026-10-15

"Equipment plus condition line. Should open when you click examine on mob or person, or actually literally anything.
It can also show stats for single items, or herblore info for herblores - any information we have, plus the info
the object provides."
Decision: Examine on anything (player, mob, item, herb) opens one view-only window: for a creature its condition
line, description and the equipment it shows (Char.Equipment {owner}, paper-doll, view only); for an item its
stats card and what examining it says; for a herb its herblore info. Everything we already know plus the reply.
Depends on FIX.189 (MMapper dropping the "X is using:" block).

### User decision, 2026-10-15 (refines the answer above)

"I'd prefer the examine of another person to end with showing a small popup, which does not block hotkeys etc. Popup
should show the condition and equipment, maybe also the short desc. Only if I trigger it, not capture mode. Log may
skip this."

### User decision, 2026-10-15 (the client's own looks)

"Background looks should not show up in log or popups. I'd like to know they are running though. Maybe add a line in
the log — examining X. Sometimes these extra commands might be deadly."
Decision: the collector's looks and examines never bring up the card (as built below) and their replies stay out of
the Log and the screen messages; each writes one muted `· examining X (auto)` line in the Log instead. Built as
FIX.213 (night-quiet-looks), which also lists every command the client sends by itself. This confirms the reading of
"not capture mode" below as the client's own looks.

## Built (night-examine-popup, 2026-10-15): the examine card

- `src/runtime/hud/examine_popup.gd` (ExaminePopup, on the HUD's popup layer): when the player's own examine of a figure of
  the room is answered, a small card at the top right of the world's part of the screen (`Hud.free_rect`): the
  figure's name, its room line (Room.Chars `desc`), the condition line of the reply, and "<Owner> is using:" with
  every item of MMapper.Char.Equipment {owner} in MUME's order (slot label as MUME wrote it, the item's art from
  `ItemClassifier.item_texture()` where there is some, name and condition). A list taller than the world's part of
  the screen scrolls (wheel).
- Which examines: Examine on the figure's card and in the room menu (`ThingCard.take_figure()`, the one verb both
  take) and a typed `exa`/`exam`/.../`examine <word>` that names a figure here (`SessionController.run_line()`).
  `send_examine()` marks that one command; the reply is ExamineCapture's (`replied`, up to the prompt), matched by the
  command; a resolver of the card's own lets the capture wait for a player's reply (MobDatabase resolves only
  creatures). Not shown: the collector's looks and quiet reads (they go out by `send_to_mume()` and never pass
  here), a look that found nothing or in the dark (`ExamineCapture.reply_kind()`), a reply after the body moved.
- No keys, no focus: every control has FOCUS_NONE (the command line keeps the focus; hotkeys work); only the card's
  ground and its close button take clicks, its lines take none. It goes at a click outside it (the click goes on),
  its close button, a change of room, a new examine, and after 40 s with the pointer away (hovering keeps it).
- The condition line is taken from the reply as the capture hands it: the last line before "<Name> is using:", or
  the reply's last line. Items are MMapper's package; the player's own equipment is untouched (others go to
  `CharItems.others`). The Log is unchanged (FIX.189's Log.Lines may or may not come; "Log may skip this").
- Test: `tests/examine_popup_smoke.gd` (world scene, fake link) feeds the capture's `exa melrandir` reply (condition,
  "Melrandir is using:", 21 worn lines, the 21-item Char.Equipment, prompt, Log.Line).

Interpretation and questions for the user:
- "Not capture mode" was read as: not for the client's own looks (the collector, which captures descriptions, and
  quiet reads). Capture mode proper (Game > Capture everything MUME sends, LiveCapture) is on by default and only
  writes files; the card does not ask it. If the user meant that the card must stay away while LiveCapture is on, it
  would never show for him with the defaults: to be asked.
- `look <someone>` / `look at <someone>` (MUME shows the same block) does not bring the card up: only examine. Ask.
- The 40 s time, the place (top right of the world's part) and closing with no key (no Escape, as asked) are the
  defaults chosen; to be confirmed live.
- A creature's long description is not on the card (only its room line); add it if wanted.

Remaining of FEAT.33 (out of scope now): examining an item (its stats card and what examining it says), herblore
info for herbs, item hover cards in the examine card, the paper-doll view.

## Handoff / resume

Updated: 2026-10-15
Commit: Indemma feat/examine-popup (see the report's SHA)
Implemented: the examine card for the player's own examine of a figure (see Built)
Validation: `tests/examine_popup_smoke.gd` 27 checks ok; quick gate (see the branch report)
Next action: the user checks live: in Fornost or Bree, Examine a player from the right-click menu and type
`exa <player>`: a small card top right with name, room line, condition and gear; typing and hotkeys work while it is
up; it goes with a click elsewhere, its ×, walking out, or after 40 s. Examine a creature (a townsman): its condition,
its gear if it shows any. With the collector on, its own looks bring up nothing.
Blockers / unverified: live look and placement; the questions under Built.
Proposed TODO / changelog text: FEAT.33 examining someone yourself ends with a small card of their condition and
what they wear; it takes no keys and goes at a click elsewhere.

## Note (2026-10-17)

FEAT.58 decision 8: the details dialog gets a button showing the examined figure as a doll; it should be this
view-only doll. Build them together.

## Handoff (2026-10-17, with FEAT.58 decision 8)

The view-only doll is built as FEAT.58's Doll button (branch `feat58-doll-mounts-2026-10-17`, see FEAT.58's Handoff):
the examined figure's equipment on the inventory's EquipmentDoll, view only, with the one item card on hover (FIX.234).
With the card now the details dialog (FEAT.58) and its rows carrying item cards, the figure part of this task is
covered; it stays needs-verification for the user's look at the doll. Not covered: examining an item (its stats card
and what examining it says) and herblore info for herbs from the 2026-10-15 answer -- proposed as a task of its own
(an ID to be allocated in the integration checkout), after which this task can be closed into FEAT.58.


## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 7d965219f (2026-10-15) names it; nothing reopened it (ticket cleanup 2026-12-01)

Audit 2026-12-17: still open: the figure part is covered by FEAT.58's Doll button, but FEAT.58 is open and examining an item is not built; `CharItems.show_others_equipment()` is still an empty stub.

## Refresh 2026-12-22

The examine card for a figure is built and FEAT.58 (the Doll button) is done, so the audit line of 2026-12-17 ("FEAT.58 is open") is out of date. Left is only examining an item: its stats card and what examining it says. The empty stub `show_others_equipment()` in src/runtime/session/char_items.gd can go.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
