---
id: "FEAT.412"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.412 — Effects as icons at lower right only (text beside the important ones), named on hover and click; the row under the portrait goes
## Goal and scope

The user, 2026-11-29: "Clicking, hovering over effects next to the avatar should explain what this effect is. Give a
name at least. Should affects appear in both below avatar and notification bar in lower right corner? I think we also
aligned to show the actual icons in right lower corner too. If important affect with additional text. Like grievous
wounds or critical." Asked which layout, the user chose: icons at the lower right only.

Today the lasting effects stand in three places: picture icons under the portrait (CharacterEffects,
src/runtime/hud/character_effects.gd; a click on a good spell recasts it), words in the lower-right status line
(EffectsStrip: "Armour · Shield · ... Poisoned · Wounds 2"), and the fading change notices (EffectNotices: "Shield
lost"). The tooltips are in the code for both views, yet the user saw no name on hover: find why (a control over them
taking the pointer, play mode's tooltip rule, or a disabled button) before building on them.

1. The lower-right status line shows the effects as icons (HudIcons, assets/ui/generated/v1; the portrait row's
   states by shape: on, waiting, faded struck through, trouble ringed), good ones first, troubles on the right.
2. An important effect carries its word beside the icon: the troubles that change what the player should do now
   (grievous/critical wounds, poisoned, bleeding, blind, snared, asleep, hungry and thirsty when they bite). The list is
   one table, not per-view code.
3. Hover shows the effect's name and what it does (CharAffects.tooltip_of()); a click shows the same as a small card
   that stays until clicked away. Recasting a good spell moves off the plain click (a double click or the cell's key;
   say which in the card).
4. The row under the portrait (CharacterEffects) is removed with its code and tests; the change notices stay.

## Acceptance

- Every effect at the lower right is an icon, the important ones with their word; none under the portrait.
- Hovering or clicking any icon names it; a smoke hovers one and reads the tooltip.

## Validation

effects strip smokes, a HUD capture (hud_capture.gd, now safe: FIX.697), quick_gate. No bake.

## Decisions and evidence

- The user's layout choice, 2026-11-29: "Icons lower right only".

## The user's choice after the play test (2026-11-30, via the coordinator; ADR 0191)

"The negative effects should go UP on the list, i.e. pop up and move up aligned to the right side of the screen.
Positive build the same line as near avatar." Close to option 2 below, with option 5's data: the troubles stand in a
column up the right edge over the figures (the newest at its foot, the rows over it move up, the oldest fold into "+N"
under the minimap), the good effects only in the row under the portrait; the place table's `state` is `frame` or
`status` per class.

## Options for splitting the effects between the two places (for the user's play test)

The user, 2026-11-30 08:55 (via the coordinator): "Restore it. Check the original design, there were some ideas how to
split effects. Let's just duplicate display for now, I will play test and decide." Both places now show every effect.
The earlier "Icons lower right only" was the coordinator's misreading for the row under the portrait.

1. The HUD v1 spec (docs/specs/hud-v1.md §5 and §8, "Three presentations share one state/event model"): the row under
   the bars holds the **maintained state**, stable watched slots for Armour, Shield, Sanctuary and the player's own
   choices, each on, off, waiting or unknown, overflow through "+N"; the lower right holds the **ongoing troubles**
   (bleeding, wounds, blind, poison, hunger and thirst, exhaustion) under the change stream.
2. The user, 2026-10-02 (EffectsStrip's header): the middle of the status line for "permanent positive casts - armour,
   shield, bless, sanctuary, bob, strength"; the negative effects "bubble up" at the right end and stay there. Split:
   good spells low in the middle, troubles at the right; the portrait row then needs a role of its own (option 1's
   watched slots, or none).
3. FEAT.412 as first written (2026-11-29): icons at the lower right only, the important troubles with their word; the
   portrait row goes. (Built and landed in part A, now undone for the play test.)
4. Duplicate (now, 2026-11-30): both show everything; the strip has the card, the double click and the rings, the
   portrait row keeps its single click to recast.
5. By the place table (data/ui/message_places.json): each class's `state` place could name the portrait row for spell
   and boon and the status line for the troubles, so the split is data, not view code (ADR 0184), whichever of 1-3 the
   user picks.

## Handoff / resume

Updated: 2026-11-30 CET
Parent: FEAT.419 (game messages: one catalogue and one table); this ticket is its lower-right step.
Commit: A landed (93b4d68f1), B landed (e9be52c63); the portrait row restored (fix/portrait-effects-back-1130, landed);
C, the split by ADR 0191, on feat/effects-split-412.
Implemented: C: EffectsStrip draws only the troubles, as a right-edge column (Mark.mirrored: the icon at the edge, the
word left of it; column_of(): oldest first by when each came, RANK among those that came together; place_row(): a
row that moves slides over SLIDE_SECONDS); the HUD gives it the room from the figures up to the minimap's foot less the
change notices', which stand over its rows; CharacterEffects holds the good effects only; MessagePlaces.state_of() and
the place `frame` (spell, boon, being).
Validation: effects_strip_smoke rewritten for the column (rows, slide, "+N", narrow, the HUD's place, a real hover and
click on a trouble), hud_top_band_smoke, unit_frame_smoke, group_frames_smoke, test_message_places; a capture.
Next action: land C; the user looks at it in play.
Blockers / unverified: none.

## Refresh 2026-12-22

Part C is on main as well (ADR 0191): src/runtime/hud/effects_strip.gd draws the troubles as a mirrored column at the right edge. "Next action: land C" is over. Open: an independent review and the named checks (tests/effects_strip_smoke.gd, tests/hud_top_band_smoke.gd).

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
