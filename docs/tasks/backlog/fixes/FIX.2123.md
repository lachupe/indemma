---
id: "FIX.2123"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Ten map edits 1227"
verification: {"scenario": "The icon row in three groups, Abandon on a led mount, target and door written out, the own card with postures"}
topic_plan: "self"
fast_check: "tests/hud_lower_right_smoke.gd"
deep_check: "tests/status_line_smoke.gd"
review: {"reviewer": "Review FIX.2123 release buttons", "model": "claude-sonnet-5-5", "day": "2026-12-27", "sha": "d7b81cf71aa2", "verdict": "land", "check": ["thing_card_smoke"], "source": "<storage>/mapedits-1227/ten/review-2123.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "baking"
branch: "fix/corner-release-1227@eec5e0cdc3"
worktree: "mume3d-corner-release-1227"
stage_note: "package r050h"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-corner-release-1227", "branch": "fix/corner-release-1227@eec5e0cdc3", "started": "2026-12-27T23:07:36Z"}
---

# FIX.2123 — Lower right for the release: grouped icons, Abandon on a follower's card, and the variables under their own names
## Goal and scope

Request: the user, 2026-12-27, for the release:
- "did we get the additional options in left click card? group, follow etc, listed in some ticket"
- "did we group the icons down below on the right side? there was a ticket and idea to group them with a separator. Sort of room actions, account actions etc"
- "Also, write the Tgt fully, write the actual variable name"
- "Add abandon. Do we have rest / sit, sleep, wake, stand? This may be all two buttons, may be actually in OWN card, when clicking on yourself. May be also in the panels,"
- "Please, add all listed commands quickly. The buttons should be two, alternating. sleep and rest when you stand, sleep and stand when you rest, wake and stand when you sleep (stand is actually wake and stand, two commands)"
- "To abandon a player zou have to drop him", "drop name, to make someone unfollow"
Outcome: thin separators group the lower right icons (parts 1 and 5 of FEAT.812 that FEAT.832 left); Abandon on the led mount's card; the pills read the variables' own names; a click on yourself opens your own card with the postures. FEAT.812's wider corner and icon audit are left out.
Depends on: FEAT.832, FIX.2118, FEAT.803 (the posture menu at the avatar)
Constraints: ADR 0491 (windows keep room and controls in view); nothing is sent without a click

Fact and owner: the postures and their commands: src/runtime/hud/unit_frame.gd; the card's verbs: src/runtime/hud/subject_verbs.gd; the icon row: src/runtime/hud/system_buttons.gd; the pills: src/runtime/hud/variables_line.gd

## Acceptance

- The lower right row stands in three groups with a thin upright line between: Info, Inventory, Skills, Trophies; Trading, Inn, Guild; Account, Profile.
- The card of the mount the player leads offers Abandon, which sends `abandon` (MUME's help: it makes a led mount stop following, and takes no name). The card of a player who follows you offers Abandon, which sends `drop NAME`. No other card has it.
- The two pills read `target: ...` and `door: ...`, the names a player types as $target and $door.
- A left click on the player's own figure opens an own card with two alternating buttons: standing: Sleep, Rest; resting or sitting: Sleep, Stand; sleeping: Wake, Stand (`wake`, then `stand`).
- The avatar's posture menu offers Sit too.

## Validation

hud_lower_right_smoke, status_line_smoke, hud_on_change_smoke, thing_card_smoke, examine_popup_smoke, key_hints_smoke; pictures for the user.

## Decisions and evidence

mume.org/help/abandon, /drop and /sit, read 2026-12-27.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: branch fix/corner-release-1227, from integration/nonbake-1227
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: build
Blockers / unverified: none

## Independent review 2026-12-27 · d7b81cf71aa2 · Review FIX.2123 release buttons

- reviewer: Review FIX.2123 release buttons
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: d7b81cf71aa2
- verdict: land
- check: thing_card_smoke
- source: <storage>/mapedits-1227/ten/review-2123.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80
