---
id: "FEAT.725"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "UX & UI track: finish and land"
verification: {"scenario": "Settings lists Developer first with every surviving entry, and the drop-down has no Developer submenu"}
topic_plan: "self"
fast_check: "tests/menu_smoke.gd"
deep_check: "tests/weather_smoke.gd, tests/demo_studio_smoke.gd, tests/offline_world_smoke.gd"
stage: "handed-over"
branch: "prep/developer-page-merge-1222@2e4c3b15325af323f83b9c7ffe2634dad63d9d43"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23, gate --landing 100 of 100 at 2e4c3b1532, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "prep/developer-page-merge-1222@2e4c3b15325af323f83b9c7ffe2634dad63d9d43", "started": "2026-12-23T00:30:31Z"}
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Developer page session, UX & UI track session", "Game UX/UI", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), three rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "cc29beec7905", "verdict": "land", "check": ["menu_smoke", "settings_window_smoke"], "source": "side-session notes: review-final-ux-1222.md, review-deltas-1222.md (second round 2026-12-23); the user: 'Land, but move developer option down in the menu left, last point' (relayed)", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
---

# FEAT.725 — Settings: a Developer page, first in the list, that takes over the whole Developer menu

## Goal and scope

The user, 2026-12-22: "Add developer menu in settings. Place developer menu as first. Consider, what else belongs.
Tell MUME Testing session that his option belongs here. Remove developer menu from the usial settings drop down, place
everything in this tab, everything that survives and is still needed."

One page "Developer" in the Settings window, first in its list. The Developer submenu leaves the drop-down menu, and
every entry has one home.

| Entry today | After |
| --- | --- |
| Settings › Profiles & Data › "Developer menu" (the switch) | the page's first row, "Developer options" |
| Developer › Edit the overlay; Overlay › Load, Save as, Default, Indoor / outdoor, Keep room props, Props in this room | group "Map overlay" on the page, as long as FEAT.286 (retiring the editor, held by the user) is open |
| Developer › Sky › Follow the game, Time of day, Moon, Weather, Ground | group "Sky and weather preview", one choice row each |
| Developer › Mobs | group "Tools" |
| Developer › Demo studio… | group "Tools" |
| Examine automatically › Developer (Gameplay & Discovery) | stays: one value of a player's setting |
| Interface & HUD › Frame times | stays: players use it when they report slowness |
| Profiles & Data › "Capture everything MUME sends", "Open session logs" | stay: capture is on for every player, who must be able to turn it off without the developer options |
| The inspector's option for an attached session (FEAT.720) | group "Inspector" on the page; FEAT.720 adds its own rows |

Rules:
- With the switch off the page is still first and shows only the switch and one line saying what it opens.
- Settings opened without a page named does not open on Developer while the switch is off; it opens where it does today.
- `#dev ...` commands and their keys keep working as they do; the entries' ids stay, only their path changes.
- The demo studio's own menu (`Developer/Studio`, only inside the studio) needs a place that does not bring the
  Developer submenu back to the game's drop-down.

Not included: new developer features; retiring the overlay editor (FEAT.286); the inspector's rows (FEAT.720).
Related: ADR 0165 (menu cleanup), FEAT.59 (menu registry), FEAT.720 (inspector), FEAT.722 (`#inspect`).

## Acceptance

- The Settings window lists Developer first; the Game drop-down has no Developer submenu, switch on or off.
- Every entry of the table is on the page with the switch on, does what it did, and shows its tick or choice.
- With the switch off none of them shows, and the overlay editor closes as today.
- Another feature can add a group or row to the page through the menu registry, without a change to the Settings window.
- Texts, help, the player guide and the client's own manual name the new place; no text names the old one.

## Validation

- `tests/menu_smoke.gd`, `tests/offline_world_smoke.gd`, `tests/weather_smoke.gd`, `tests/demo_studio_smoke.gd`,
  `tests/developer_words_smoke.gd`; `tools/hud_capture.gd` follows the new paths
- A picture of the page, switch on and off, for the user before it lands

## Decisions and evidence

- Which entries stay outside the page (table above) is this session's proposal, not the user's decision.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: build it in its own worktree
Blockers / unverified: whether each overlay entry still works

## Agreed with MUME Testing 2026-12-22

FEAT.720 adds no rows today; it listens to the switch. MenuRegistry.developer, developer_changed and set_developer keep their names. FEAT.720 adds the tooltip sentence that a session on this computer can attach and act. A later row 'Allowed address' goes in a group 'Inspector' on this page.

## Built 2026-12-22

feat/developer-page-1222 @ f86e62e781, nothing run yet (machine frozen). Correction: FEAT.286 is done, not open: the props editor stays, so the group 'Map overlay' stays. Demo studio's own menu now hangs at Game › Studio, inside the studio only. Fog has its own list beside Weather. A list with nothing chosen shows blank on every Settings page. Weak entry by reading: Indoor / outdoor changes nothing visible before the next bake (overlay_document.gd cycle_environment). Next: fresh review, then the tests the worker named, then pictures for the user.

## Reviewed and repaired 2026-12-22

Fresh review of f86e62e781: land after tests, no blocker (<storage>/topics/ux-review-1221/review-725.md). Its five findings are repaired and the branch is rebased on main ea460cbaac: feat/developer-page-1222 @ eea250d6fb. 'Player scripts' stays in Profiles & Data under the heading Scripts. Switching the options off ends a sky, weather or ground preview chosen on the page; offline and studio previews stay. Tests queued one at a time, logs in <storage>/topics/ux-review-1221/tests-725/. Then two pictures (Orga has them on its list) and the user's look before landing.

## Note 2026-12-22

All 8 tests picked for the merged tip 6bfd10b48e are green. demo_studio_smoke was red before only because the creature models of FEAT.662 were missing on disk; green after tools/store.sh pull --local. Waits for the user's look at the pictures (job ux-pictures, storage/topics/ux-review-1221/pictures/developer-page).

## Pictures paused 2026-12-22

The coordinator, 09:47: the user said "skip more screenshots for now", so job ux-pictures is taken out of the queue until the user asks. FIX.1399: the 1920x1080 pair exists and was sent to the user (pictures/alt-1920x1080), judged clean by this session: no overlap, all 12 icons named; 1280x720 is missing. FEAT.725: no picture yet. Both still wait for the user before landing.

## Pictures ordered 2026-12-22

The user, 2026-12-22, asked "Take the Developer page pictures with this afternoon's run (FEAT.725)?": "Yes, take them" (relayed by the session "Wrapping up"). Two views, Developer off and on, together with the Client pictures at the go of the coordinator. The page lands only after the yes of the user to the pictures. To say with them: Indoor / outdoor changes nothing visible before the next bake.

## Shared row with FEAT.720 2026-12-22

Agreed with the session "C++ libraries and sync" (FEAT.720, feat/720-inspector @ c2aa76af5a, with the coordinator): the tooltip of "Developer options" must say that a session on this computer can then look into the game and act in it. Whichever branch lands second adds the sentence, most likely this page. TO DO before PLEASE LAND: if FEAT.720 is on main, add it here; if this page lands first, tell that session.

## Note 2026-12-23

The user was asked 'may the Developer page land with the look in its two pictures?' (settings-developer.png and settings-developer-on.png, <storage>/client-1222/pictures/1222-2221/developer) and answered on 2026-12-23, relayed by the session Wrapping up: "Yes, land it". It covers this look only. The sentence 'While it is on, a session on this computer can look into the game and act in it.' (63a49f21d5) was added after the pictures. Still needed: room_moves_smoke explained by the comparison with main, and a green landing gate.

## Note 2026-12-23

The user, 2026-12-23, relayed by the session Wrapping up, to the question whether the Developer page may land with the look in its two pictures: "Land, but move developer option down in the menu left, last point". Read as: in the list on the left of the Settings window, Developer is the very last entry, below everything else. No new picture round needed.

## Note 2026-12-23

room_moves_smoke explained, 2026-12-23: the one red check ('Through the eyes rooms are built 5 rooms out in the open and 5 under a roof') fails the same way on origin/main 76c289aa26, twice. The test is parked (tests/tiers.txt) and runs on a made-up map that never went through the bake, so the room is not known as roofed. The Developer page is not the cause; nothing of the page changes for it.

## Independent review 2026-12-23 · cc29beec7905 · fresh reviewer agents (indemma-reviewer), three rounds

- reviewer: fresh reviewer agents (indemma-reviewer), three rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: cc29beec7905
- verdict: land
- check: menu_smoke, settings_window_smoke
- source: side-session notes: review-final-ux-1222.md, review-deltas-1222.md (second round 2026-12-23); the user: 'Land, but move developer option down in the menu left, last point' (relayed)
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
