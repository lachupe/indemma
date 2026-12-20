---
id: "FEAT.696"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Laptop performance and shader tracks"
verification: {"scenario": "offline play shows the World menu and the three buttons; a new offline game runs a 2-minute day and changing weather; online play shows neither and MUME's sky stands"}
topic_plan: "self"
fast_check: "offline world smoke"
deep_check: "user look in offline play"
implementers: ["174c063e-383c-400e-b8fe-65f24f85a6a7", "Laptop performance and shader tracks"]
stage: "handed-over"
branch: "feat/696-offline-world-1220@b2224c5a7b"
worktree: "mume3d-feat696"
stage_note: "gate --landing passed on the test machine; the user's look in offline play after landing"
assignment: {"session": "174c063e-383c-400e-b8fe-65f24f85a6a7", "name": "Laptop performance and shader tracks", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-feat696", "branch": "feat/696-offline-world-1220@b2224c5a7b", "started": "2026-12-20T16:51:35Z"}
---

# FEAT.696 — Offline play controls: weather, ground, time and darkness in the menu and by the zone icon; 2-minute day and slowly changing random weather by default
## Goal and scope

Request: the user, 2026-12-20 (exact words): "Please, reshape the developers menu. In oflfine mode it's points:
weather, ground, time etc should be available in the menu. May be even as buttons next to the zone icon below minimap.
I.e. take a look at the developers menu and enable buttons interesting for the normal user playing in the offline mode.
Per default enable 2 minutes day and also add slowly changing randomized weather, ground and darkness, cloud etc."
Outcome: in offline play, the developer menu's world controls a normal player cares about (weather, ground, time of day,
darkness, clouds and the like) are in the player's menu, and maybe as buttons beside the zone icon under the minimap;
offline play starts with a 2-minute day and weather, ground, darkness and clouds that change slowly at random.
Depends on: none.
Constraints: offline only; developer-only controls stay in the developer menu; the user's restrained screen text and
no play-mode tooltips rules.

## Acceptance

- The developer menu is reviewed and its offline-useful entries named; those show in the offline player's menu.
- Buttons by the zone icon (if kept after the review) switch the same settings.
- A new offline game runs a 2-minute day and slowly changing random weather, ground, darkness and clouds by default.

## Validation

A smoke on the offline menu entries and the defaults; the user's look in offline play.

## Note 2026-12-20

The user, 2026-12-20, on placement: 'World menu + 3 buttons' - a World menu on the bar in offline play (time of day, day length, weather, fog, Darkness, ground, Changing weather on/off) plus three small buttons beside the zone picture under the minimap: Time, Weather, Ground; a click steps to the next option, a right click opens that part of the menu.

## Note 2026-12-20

Decided by the session (reversible detail): changing weather steps every 3-6 real minutes between neighbouring skies (clear, cloudy, rain, storm; snow and blizzard when cold), fog now and then; the ground follows the weather (snow lays snow, rain wets, clear dries); the Darkness comes rarely (about 1 change in 12) and lasts one step. Day length: 2 minutes by default in offline play, also 10 minutes and Stopped in the World menu.
