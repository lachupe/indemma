---
id: "FIX.241"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.241"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.241 — Innkeeper card: Rent seems dead, Rent now? stands beside it
## Goal and scope

The user, 2026-10-17, with a screenshot of the innkeeper's card (price line "21 copper a day · enough for one month",
buttons "Rent" and an orange "Rent now?", an orange warning "Renting stores what you carry and takes the character out
of the game."): "pressing rent here does nothing; rent now actually works, but the UI is strange."

Today (src/runtime/hud/subject_verbs.gd keeper verbs): the price is asked separately (`inn.offer`), Rent is an ARM verb that
sends nothing and adds "Rent now?" (REQUEST `inn.rent`) beside it, so a second press of Rent looks dead and two rent
buttons stand side by side.

Decided (the user, 2026-10-17): "first rent makes a proposal, how much it will cost, then you can rename the button to
rent now or something." One button in one place:
1. "Rent" asks MUME's offer (`inn.offer`); the card shows the cost line (as today, muted).
2. The same button then reads "Rent now" and sends the rent (`inn.rent`). No second button beside it.
The warning stays one muted line under the cost while "Rent now" is shown (not orange). Leaving the card or the room
puts the button back to "Rent".

## Acceptance

- One rent button at a time: Rent -> cost shown -> the same button "Rent now" -> rent sent.
- No orange text; the warning is muted.

## Validation

keeper_card_smoke (both presses, the label change, reset on close); the look is the user's.

## Decisions and evidence

- Closed 2026-10-25 by test: keeper_card_smoke (one rent button: Rent, then the same button reads Rent now and rents; muted warning, no orange; reset on close), fast tier passed on 9bbb62649.

Recorded in the feature discussion session, 2026-10-17. The same card shows Examine/Ask/Say and the friend marks;
FEAT.58 made the details dialog the place for figure verbs: whether the keeper card keeps them is left to the worker to
align with FEAT.58 decision 5 (keeper verbs first in the dialog's column).

## Handoff (2026-10-17)

Branch `fix-ui-defects-2026-10-17` (worktree mume3d-ui-fixes); gate and SHA in the
coordinator handoff. What changed: one rent button (src/runtime/hud/subject_verbs.gd `keeper()`, src/runtime/hud/thing_card.gd): "Rent" (id `rent`,
REQUEST `inn.offer`) asks the price; when that asking ends with a price (`on_operation()` -> `arm()`), the same button
reads "Rent now" (REQUEST `inn.rent`) and the inn's warning is one muted (DIM) line under the price; an innkeeper's
card grows upward (keeps its bottom edge), so the button stays under the pointer. ARM_GUARD (0.4 s) still ignores a press right after the change.
Closing the card or leaving the room puts it back to "Rent". The separate Price button, the ARM kind, "Rent now?" and the
warm (orange) styling are gone. From the details dialog, Rent brings the card up and asks there (or opens the inn's
dialog where the card cannot come up). The keeper card keeps Examine/Ask/Say and the marks (FEAT.58 decision 5 keeps the
keeper verbs first in the dialog's column; nothing removed). docs/room-card.md updated.
Validation: keeper_card_smoke (both presses, the label change, muted warning, guard, reset on close, refusals).
Not verified: the look (the user's).
