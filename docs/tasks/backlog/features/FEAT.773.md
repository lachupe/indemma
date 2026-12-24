---
id: "FEAT.773"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"test": "Pause gives a still noon, clear sky, dry ground, no fog or Darkness, and nothing changes; pressing again runs day and weather on. A click on Time, Weather or Ground opens its list with the present one ticked and changes nothing by itself"}
worker_size: "small"
topic_plan: "self"
fast_check: "offline_world_smoke"
deep_check: "none: client HUD only"
stage: "handed-over"
branch: "feat/773-offline-buttons-1225"
worktree: "mume3d-offline-buttons"
assignment: {"session": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-offline-buttons", "branch": "feat/773-offline-buttons-1225", "started": "2026-12-24T23:27:56Z"}
implementers: ["5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "Small fixes"]
review: {"reviewer": "indemma-reviewer (fresh read-only agent, Opus)", "day": "2026-12-25", "sha": "1b95aadd9738", "verdict": "land", "check": ["offline_world_smoke"], "source": "storage/small-fixes-1225/review.md", "topic": {}, "recorded_by": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7"}
---

# FEAT.773 — Offline world buttons: a pause and go-on button, and buttons that open their list
## Goal and scope

Request: the user's words below (2026-12-25).
Outcome: the row under the minimap (offline play only, `OfflineWorld`) gets a small pause / go-on button, and its three buttons say what a click does.
Unchanged: the World menu's entries, the two-minute day and changing weather by default, the row's place (MAPEDIT.1525), online play.
Fact and owner: none new; the offline world's state is `OfflineWorld`'s.

## Acceptance

- A small button in the row pauses: noon, clear sky, dry ground, no fog, no Darkness; the hour stands still and the weather no longer changes by itself.
- Pressed again it goes on: the day runs at the chosen length and the weather changes again.
- Its picture and tooltip say what a press will do. It never disagrees with World > Changing weather or World > Day length.
- While paused, choosing a time, weather or ground shows that and stays paused.
- A left click on Time, Weather or Ground opens that list, the present entry ticked, and changes nothing by itself; the button shows the present state and a mark that it opens a list (as "Map ▾").

## Validation

- check: offline_world_smoke
- check: menu_smoke

## Decisions and evidence

The user asked for the button and said the labels are unclear. The assistant decided (reversible): click opens the list instead of stepping to the next entry.

## Handoff / resume

Next action: the worker builds it, then one independent review.

## The user's words 2026-12-25

To the buttons Noon Clear Dry under the minimap - add some small button to start / stop cycling randomly. May be reset to normal sunny day with no weather and stop randomly cycling. Press again and it goes on. Also the buttons are not quite clear. When its night the button says Night. But you click n it and it becomes day

## Independent review 2026-12-25 · 1b95aadd9738 · indemma-reviewer (fresh read-only agent, Opus)

- reviewer: indemma-reviewer (fresh read-only agent, Opus)
- day: 2026-12-25
- sha: 1b95aadd9738
- verdict: land
- check: offline_world_smoke
- source: storage/small-fixes-1225/review.md
- recorded_by: 5ecc9e93-87be-5f95-9c96-cd78e101d8e7
