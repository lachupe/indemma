---
id: "FEAT.498"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.498 — Effects display: one home each; good and bad told apart by colour and shape; events in the right stream
## Goal and scope

The user, 2026-12-03:
> About the notification bars at the chars avatar and at the status panel - how do we do it? Keep both? The positive
> and negative effects need to be distinguished all the time anyways.
> The avatar keeps effects and a bit more (this gmcp state, may be more?)
> Notification panel on the right hosts events like level up, finding new zone (we have it, right?)
> May be more as well?
> At the same time this is the status panel, so status belongs here.
> Duplication? same bar as next to avatar plus notifications about changes going up and fading slowly?

Then, on group members' buffs: "Oh well. What do we have from GMCP?" (GMCP gives group members only position, riding,
blind, bashed, slept, poisoned, wounded, snared, hungry, thirsty, waiting, sanctuary and the pools; MUME will not add
more, `help gmcp`: "not providing additional information over GMCP that might disadvantage players on more basic
clients"; `<storage>/mume-docs-audit/GMCP.md`).

The plan (proposed in the session; the user's 2026-11-30 split stays: "The negative effects should go UP on the list
... Positive build the same line as near avatar"):
- The avatar row, "how I am now": the state first (avatar.state), the good effects, then a small red trouble count
  (▲N; hover or click lists them). The full trouble list stays in the right column.
- Group cards: the state, the GMCP troubles as small red marks, sanctuary as the one good mark.
- The right panel, status and events: the troubles column, the figures and the modes as now; the fading change stream
  over them grows from effect changes into events: level up, a new zone found, an achievement (`Event.Achieved`, today a
  stub), xp/tp to level, rent, death. Each event a row of the one place table (data/ui/message_places.json, ADR
  0184), a new class `event`; no view decides where a moment goes.
- Good and bad told apart everywhere, by colour and by shape (colour-blind safe): good round with a gold rim, bad square
  with a red rim, critical pulsing; one mark set used by the avatar row, the troubles column, the group cards and the
  stream (the Look owner, FEAT.493, gives the colours).

Fact and owner: `ui.effect_mark` (new: how a good, bad or critical effect is marked), one owner; the places stay
MessagePlaces'.

## Acceptance

- No effect is shown as a full bar in two places; the avatar's trouble count matches the right column.
- A level up, a new zone and an achievement each show once in the stream and fade.
- Good, bad and critical are distinguishable in a greyscale capture.

## Validation

Smoke tests over the place table (every event class has a row) and the mark set; captures of the avatar, the corner and
a group card with good and bad effects.

## Decisions and evidence

- Buffs of other group members (armour, shield...) are not shown: GMCP does not carry them and MUME will not; a shared
  channel between clients (Pandora's way) is not planned.
- Open for the user: the avatar's trouble count (the user: "May be, may be"), shown here as proposed; a picture decides.

## Handoff / resume

Updated: 2026-12-03 (CET)
Commit: none yet
Implemented: nothing yet; ticket filed.
Validation: none
Next action: after the bindings (FEAT.478), in Fable's UI order (`<storage>/fable-1203-review/PLAN.md`).
Blockers / unverified: none
