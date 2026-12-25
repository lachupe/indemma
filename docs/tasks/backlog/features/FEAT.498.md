---
id: "FEAT.498"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

## Answer 2026-12-03 (Fable's design, `<storage>/fable-1203-review/EFFECTS.md`, and the user)

The user, after the GMCP list: "So we get this Flags: blind, bashed, slept, poisoned, wounded, snared, hungry,
thirsty, waiting, sanctuary. We can keep it up there and consider adding additional communication module later. For
our own char - don't know. Ask fable for opinion" and "Shall we replace this aggressive, wimpy, spellcasting and
paranoid texts with some nice icons, may be?"

Fable's design (EFFECTS.md) is the plan, with the user's answers:
- Avatar row: the state word first (`standing` muted), the good spells as bare pictures with a foot bar. The trouble
  pointer: the user, "Only if troubles do not fit. I think they usually should": no pointer while the lower right's
  troubles column shows them all; a small count square only once the column folds ("+N").
- Lower right: the troubles column (harm only, each row with its word), figures, modes, the fading stream over it.
- Good, bad, critical told apart by place, then shape, then colour: good unframed, bad a square frame, critical a
  heavier danger frame with a filled corner and a pulse. No gold rim (changes this record's first text).
- Locks ("No quit") leave the column: a padlock in the modes row.
- Group cards: the same three slots; a member's troubles as square marks, hungry and thirsty in the tooltip; only
  GMCP's flags. A sharing module between clients: nothing built; the good slot is a list, marks keyed by effect name
  and side, one `source` value reserved ("told by another client"); a MUME rules question first.
- Stream events, a new place-table class `event` (a gold diamond): level up (none exists today), a new zone
  (`zone_notice.gd` folds into the stream), Event.Achieved, "travel points missing", "you can quit now",
  sunrise/sunset/darkness (an alert for sun-harmed races), mode changes; death an alert by the avatar plus one critical
  line; rent, group joins and leaves, tells stay out.
- XP: the user chose one muted line per kill ("+1,240 xp"), joined within a fight, from GMCP Char.Vitals' xp change
  (no `stat` needed); a setting turns it off.
- Modes row: the user chose Fable's symbol + dots: one glyph per mode, dots for its set with the current lit, the word
  only when not "normal". Alertness: an eye, hidden at normal, no dots until its full list is seen live. Wimpy: the
  draggable mark on the HP bar gets the feather glyph and turns `warning` at or under it. A click and FEAT.478's cycle
  strip open the same scale. Icons drawn (assets/ui/icons/buttons/ has wimpy, aggressive, berserk, cast, flee); an eye
  and a padlock are new; no game-icons.net.

## Handoff / resume

Updated: 2026-12-03 (CET)
Commit: none yet
Implemented: nothing yet; ticket filed.
Validation: none
Next action: EFFECTS.md's three slices, after the bindings (FEAT.478), in Fable's UI order (`<storage>/fable-1203-review/PLAN.md`).
Blockers / unverified: none

## Answer 2026-12-04 (affect words)

The user, live: "No need to write text messages on affects, on most of them, i guess. May be armour, shield and
sanctuary down, but for sure not thirsty and hungry"; asked which text, "The lines that appear near my char oin the
screen saying thirstuy and hungry refreshed". Done on fix/run-in-place: words float beside a figure for an affect only
where the place table calls the moment critical (armour, shield, sanctuary lost); every other affect up, renewed or
down is the wash alone; hunger and thirst coming and going are no change line either (the troubles' column shows them).

## Answer 2026-12-21 (urgency and sounds)

The UX review of 2026-12-21 found that Hungry, Poisoned and a grievous wound share one yellow style. The user: "Extend FEAT 498, I like the idea. Also sounds? There for sure should be different sounds for different real bad events - poisons, wounds, backstab - think of some more?" Added to the scope: - Three urgencies in the troubles column, told apart by frame and by colour: needs (hunger, thirst) quiet; troubles that weaken; dangers (poison, bleeding, grievous wounds, blindness, sleep, paralysis) loud. The class and severity in data/ui/message_places.json decide, no view does. - A sound of its own for each real bad event, once when it starts, never on a repeat or a bleed tick. Proposed sound list, for the user to cut or add to (proposal, not a decision): 1. poison takes hold; 2. a deep or worse wound, bleeding starts; 3. you are backstabbed; 4. you are bashed down; 5. blinded; 6. put to sleep, held or webbed; 7. sanctuary, armour or shield lost; 8. health falls under the wimpy, then a second, stronger one at "bad" or worse; 9. disarmed; 10. an enemy enters while you rest or sleep; 11. a group member is close to dying; 12. a curse, disease or black breath; 13. too exhausted to flee. Hunger and thirst stay silent (the user, 2026-12-04, on their text lines). Known facts: the catalogue has one wanted entry for all of these, note.bad_up (no file yet), and note.bad_down for relief; message_places.json says "no sound" in its rules, which this replaces for the events above. Which of the thirteen arrive as typed facts from MMapper has not been checked. Added acceptance: - In a greyscale picture a need, a trouble and a danger are told apart. - Each chosen event plays its own sound once at its start, from the typed event, and none on a repeat.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
