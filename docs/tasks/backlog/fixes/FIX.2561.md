---
id: "FIX.2561"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"test": "rooster_death_smoke: a wolf without a figure dies, its drawn look-alike stands"}
topic_plan: "self"
fast_check: "tests/rooster_death_smoke.gd"
deep_check: "landing gate"
---

# FIX.2561 — In a big crowd the death of a creature without a drawn figure still fells a living one of its name
## Goal and scope

Request: the independent review of FIX.2557, 2027-01-02, finding 3; the user's words behind it stand in FIX.2557.
Outcome: a death line never fells a living creature, also when the dead one had no drawn figure.

## Acceptance

- With the dead creature not drawn, its living look-alike stays standing and visible.
- The kill still gives one notice.

## Validation

rooster_death_smoke

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Facts 2027-01-02

Found in the independent review of FIX.2557; older than that fix. CombatStates.on_death() (src/runtime/world/combat_states.gd) asks RoomOccupants.dying_departure(name) and, when nobody by that name is departing, falls back to dir.figure(name). Case: a crowd larger than what is drawn, MUME sends Room.Chars.Remove 5 for a wolf that had no figure, then the death line 'A black wolf': the living, drawn wolf 3 falls. Not seen in a log. Direction: MUME always removes the dead before the line (all 19 logged pairs), so a listed creature of that name that has just left is the dead one even without a figure; then no figure falls. ShownPeople.was_listed keeps such a list for RoomChars. Acceptance: with the dead one not drawn, its living look-alike stays standing, and the kill still gives one notice.
