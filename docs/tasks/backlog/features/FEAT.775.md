---
id: "FEAT.775"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "One strip at the window's top right edge holds music, the status marks, the time, the link mark, report and, in the corner, the gear; find and grid stand under the minimap's right corner; the link mark has no words and a click on it connects"}
worker_size: "medium"
topic_plan: "self"
fast_check: "hud_corners_smoke"
deep_check: "hud_smoke, minimap_smoke"
landed: "6e52b3cba9d6 2026-12-25"
landed_work: "f70ac65fe791"
implementers: ["5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "Small fixes"]
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "pro", "day": "2026-12-25", "sha": "f70ac65fe791", "verdict": "land", "check": ["top_strip_smoke", "hud_corners_smoke"], "source": "storage/small-fixes-1225/review-781.md", "landed": "6e52b3cba9d6 2026-12-25", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-25"
---

# FEAT.775 — One strip along the top right: music, status, link mark, report, gear; the minimap's buttons under the minimap
## Goal and scope

Request (the user, 2026-12-25): "Move the top status bar with capture fps examine mmapper to the right. Place it right on top of the screen, remove MMapper blabla leave just the link button indicator, make it clickable to connect. On the very right side place the settings button, replace the icon to something more standard

Put report button next to it, music button on the left side. 
The minimap buttons go to minimap
right under it in the right corner"
Outcome: the centred status bar and the corner's buttons become one strip along the top right edge; the minimap's own buttons (find a room, room grid) move under the minimap's right corner.
Unchanged: what each button and mark does, the bar before the game (Settings, Quit), the large map's own frame.
Constraints: ADR 0381 put the place picture directly under the minimap's right edge; the two buttons now take that corner and the picture stands left of them.

## Acceptance

- In the game one strip lies at the very top of the window, at its right edge, with nothing centred: from left to right the music button, the transcript chip and the capture, FPS and examine marks where shown, the time, the link mark, the report flag, and in the very corner the settings button. Growing texts push to the left; the time and the buttons keep their place.
- The settings button shows a gear and opens the menu it opened before.
- The link mark is an indicator without words, coloured by state, with a full click target; its tooltip says what the words said. A click connects while disconnected and cancels a waiting connection. While connected a click never drops the link by itself: it offers Disconnect.
- Find a room and the room grid stand inside the minimap's upper right corner, Find right below the gear. Under the minimap's right corner stands the place picture and, offline, to its left the time, weather, ground and pause buttons, lined up. Hidden with the minimap and under the large map as those are; the find key and Settings entries still work.
- The dark ground at the lower right stands round the figures and the mode words and ends above the system buttons.
- Nothing overlaps at 1280x720, 1600x900 and 2560x1440: strip, minimap, player frame, notices, transcript, status corner.

## Validation

- check: hud_corners_smoke
- check: hud_smoke
- check: hud_edges_smoke
- check: minimap_smoke
- check: link_quality_smoke
- check: offline_world_smoke

## Decisions and evidence

The assistant's readings (reversible): "minimap buttons" are the magnifier and the grid; "music button on the left side" is the strip's left end; the time, not named, stays in the strip. The assistant decided that a click while connected offers Disconnect instead of cutting the link, since the mark is now small.

The user after the first pictures (2026-12-25): "The minimap controps should be in the right upp corner of the minimap, right below settings button". This replaces the place right under the minimap. The assistant reads "minimap controls" as the room grid and Find; the place picture and the offline buttons stay under the minimap (reversible).

The user, the same day: "The stat panels "dark area" should be around the stat panel and ignore the buttons below". The assistant reads "stat panel" as the figures (OB, DB, PB and the mode words) at the lower right.

## Handoff / resume

Next action: the worker builds it, then one independent review.

## Independent review 2026-12-25 · 6e52b3cba9d6 · indemma-reviewer (fresh read-only agent, Opus)

- reviewer: indemma-reviewer (fresh read-only agent, Opus)
- day: 2026-12-25
- sha: 6e52b3cba9d6
- verdict: land
- check: top_strip_smoke, hud_corners_smoke
- source: storage/small-fixes-1225/review-775.md
- recorded_by: 5ecc9e93-87be-5f95-9c96-cd78e101d8e7

## Independent review 2026-12-25 · f70ac65fe791 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: pro
- day: 2026-12-25
- sha: f70ac65fe791
- verdict: land
- check: top_strip_smoke, hud_corners_smoke
- source: storage/small-fixes-1225/review-781.md
- recorded_by: unregistered
