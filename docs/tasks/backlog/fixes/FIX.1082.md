---
id: "FIX.1082"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
proven: "64a36eda8ecb 2026-12-12 collector_smoke"
closed: "2026-12-12"
---

# FIX.1082 — Auto-examine repeats mobs just examined: a mob looked at in the last 7 days is not looked at again
## Goal and scope

The user, 2026-12-11: "Also, our auto examine keeps spamming mobs we examined just now. May be do it for mobs we haven't seen or examined at least, i dont know. A week?"

Collector.mob_targets() (src/runtime/features/collector.gd) skips a mob only when MobDatabase holds its description, and
`_examined_ids` is cleared on every room change. When a look gets no reply (a timeout), or when the reply is filed under
another key (MUME renames a mob after a look, FIX.43), the same mob is examined again in the next room and the one after.

Fact and owner: collector.mob_look_due (new: the Collector decides when a mob is looked at; MobDatabase keeps when it
was last looked at, per mob key, across sessions).

## Acceptance

- An automatic examine of a mob is sent only when that mob (by its database key) has not been examined, by the
  collector or by the player, in the last 7 days; a timeout counts as examined.
- The time is kept with the mob database and survives a restart.
- A smoke: the same mob met in two rooms and again after a restart is examined once; one last examined 8 days ago is
  examined again.

## Validation

Collector smoke; quick_gate.

## Decisions and evidence

The user named the week. The game logs the user's laptop sends today show which mobs repeated (storage game-logs-1211).

## Handoff / resume

Updated: 2026-12-11 CET
Commit: 5c78b0b288 (landed 390f8410c5)
Implemented: MobDatabase.note_looked/looked_recently (7 days, kept in sources.examined) owns the rule; Collector.mob_look_due asks it; a timeout and the player's own examine count
Validation: collector_smoke week_checks (6 days, 8 days, restart, player examine); laptop quick_gate 4/4 smokes + 167 Python modules
Next action: picture/live check that a mob is not re-examined within a week
Blockers / unverified: none

## Track C triage 2026-12-11

Landed 390f8410c5 (Collector.mob_look_due, src collector.gd); only the picture check of repeated auto-examine is left.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: landed 390f8410c5; Collector.mob_look_due at collector.gd:512; only picture check left.
