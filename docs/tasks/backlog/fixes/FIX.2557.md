---
id: "FIX.2557"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixes"
verification: {"test": "rooster_death_smoke: of three black wolves one dies, its twin stands, fights and stays in sight"}
topic_plan: "self"
fast_check: "tests/rooster_death_smoke.gd twin_checks"
deep_check: "landing gate"
implementers: ["Bugfixes", "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"]
review: {"reviewer": "indemma-reviewer a2cc5f196b7227df2 (independent, read only)", "model": "opus", "day": "2027-01-02", "sha": "4dae25bd26be", "verdict": "land", "check": ["rooster_death_smoke"], "source": "storage/topics/bugfixes-session-0102/review.md", "topic": {}, "recorded_by": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"}
stage: "baking"
branch: "fix/death-and-unlisted-0102"
worktree: "mume3d-bf-session-0102"
stage_note: "package nobake0102d"
assignment: {"session": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f", "name": "Bugfixes", "machine": "archalpha", "worktree": "mume3d-bf-session-0102", "branch": "fix/death-and-unlisted-0102", "started": "2027-01-02T10:59:09Z"}
---

# FIX.2557 — One kill felled a living creature of the same name: the death cry and its R.I.P. were played as two deaths
## Goal and scope

Request: the user, 2027-01-02, in chat: "And ones i fought a pack of wolves, the last one was invisible on the screen, i right fought with a corpse and then later fought with invisible wolf."
Outcome: a kill fells the creature that died and no other; its look-alikes stand and fight on.

## Acceptance

- Of several creatures with one name, the one that died lies dead and the others stay standing and visible.
- One kill gives one death: one notice, one sound, one corpse.

## Validation

Checks: rooster_death_smoke (twin_checks), combat_smoke, containers_smoke, fight_sounds_smoke.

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

## Facts found 2027-01-02

- Session log of 2027-01-02, 11:20:43-11:23:03: five wolves, two of them "black wolf" (ids 5 and 3). At 11:22:18 MUME removes 5, then two
  death events follow: "You hear a black wolf's death cry as it collapses." and "A black wolf is dead! R.I.P."
- The first took the wolf that was leaving (die_leaving). The second found none leaving and fell on the living wolf 3 by name: it lay as a
  corpse while it fought, then faded.
- All recorded sessions: 19 kills have both lines, always cry then R.I.P. with nothing between; 6 had a living twin. MUME always took the
  dead out of Room.Chars before the lines.
- Left open: a dead creature that had no drawn figure (a big crowd) still falls back to a living one of its name in CombatStates.on_death().

## Note 2027-01-02

The case left open above is FIX.2561.

## Independent review 2027-01-02 · 09e4cb487069 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 09e4cb487069
- verdict: land
- check: rooster_death_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f

## Independent review 2027-01-02 · 89c02d134e34 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 89c02d134e34
- verdict: land
- check: rooster_death_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f

## Independent review 2027-01-02 · 4dae25bd26be · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 4dae25bd26be
- verdict: land
- check: rooster_death_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f
