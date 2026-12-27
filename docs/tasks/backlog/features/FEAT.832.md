---
id: "FEAT.832"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "UX toolbox"
verification: {"scenario": "Each button opens its window or tab with the answer; the user sees a picture first"}
topic_plan: "self"
fast_check: "menu_smoke, info_window_smoke"
deep_check: "landing gate"
review: {"reviewer": "Codex second", "model": "gpt-6.2-sol", "day": "2026-12-27", "sha": "5a67d108c166", "verdict": "land", "check": ["wave4_dialogs_smoke"], "source": "storage/mapedits-1227/ui-review2.md", "topic": {}, "recorded_by": "01a2b849-5b39-7700-85b4-8a0a16b65ae4"}
implementers: ["01a2b849-5b39-7700-85b4-8a0a16b65ae4", "01a2b84a-c9a0-7783-93b5-f394b0197c22", "Side buttons", "Toolbox", "UX toolbox", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "handed-over"
branch: "feat/side-buttons-1227c@5a67d108c166dc5d837f1dd643de228bfc9430fc"
worktree: "mume3d-side-buttons"
stage_note: "90/90 landing checks passed, handover_check clean at identical SHA in mume3d-toolbox-check-1227. Eight views reviewed, corrected Who preview shown. User requests landing. Communications stays separate."
assignment: {"session": "01a2b849-5b39-7700-85b4-8a0a16b65ae4", "name": "UX toolbox", "machine": "archalpha", "worktree": "mume3d-side-buttons", "branch": "feat/side-buttons-1227c@5a67d108c166dc5d837f1dd643de228bfc9430fc", "started": "2026-12-27T18:34:12Z"}
---

# FEAT.832 — A column of icon buttons on the right edge: Who, Where, Whois, Comms, Group, Quests, Achievements, Track, Locate, Scout and the world's news
## Goal and scope

Request (the user, 2026-12-27): "So, shall we add adidtional, for example vertical buttons panel on the right, for all the small windows and commands like who where whois (should be on a char, but may be a button -> prompt and info in dialog) etc" and, to the list proposed back: "Ah, remembered! achievements and quests"
Outcome: one narrow column of icon buttons on the right edge opens the small windows and asks the small commands.

## Acceptance

- Three groups with thin dividers. People: Who, Where, Whois, Comms. World: Quests, Achievements, News & Help. Finding: Track, Locate, Scout. Each has an icon and a name on hover.
- Who, Where, Quests, Achievements and Track ask MUME on the click and show the answer in the information window (its tab), not in the Log. Scout and Locate open their tab, which asks for the direction or name.
- Whois opens a small prompt with name suggestions, as the tell prompt has; the answer stands in the information window.
- Quests and Achievements are new tabs; the reply stands as MUME wrote it.
- Group has its own button at the avatars at the top, not in the toolbox: also without a group, and it moves with the cards.
- The column can be hidden, and that is kept between starts. Comms and News leave the row at the bottom right; Comms keeps its unread badge.
- Minimap, clock, stats and room card stay clear of it at 1280x720 and 1920x1080 (ADR 0491).
- Every window it opens has a close cross, closes on Escape, is dragged by its head and keeps its place; a second press on the button closes it.
- Nothing is sent without a click.

## Validation

A smoke that presses each button; pictures at both sizes. The user sees a picture before it lands.

## Decisions and evidence

- Takes the place of the World button of FEAT.801 and of the Social & World group of FEAT.812 (part 1). Weather, map global and the darkness map stay in FEAT.801 as later tabs of the same window and buttons of this column. Achieved toasts stay in FEAT.489 part 3.
- The user confirmed, 2026-12-27: "Yes, replace the plan of a single button. I think we need a sort of additional toolbox for the important commands and views. The windows should be movable, closeable. Group them in a way, if this is simple and makes sense"
- Layout, the user, 2026-12-27: "May be place it in the corner then? like" with this drawing:

```
        o
        o
        o
ooooo
```

  Read as an L in the bottom-right corner: the present row along the bottom, the toolbox rising from its right end up the screen edge; stats and minimap inside the L.
- The user, 2026-12-27: "Group likely deserves its own button somewhere up there near the avatars"
- The exact groups are the session's choice.
- No reply of `quests` or `achievements` was found in the logs, so they are shown unread.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: worker on feat/side-buttons-1227, from integration/client-fixes-1227
Blockers / unverified: none

## Independent review 2026-12-27 · 4d50d3081fe2 · Codex second

- reviewer: Codex second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: 4d50d3081fe2
- verdict: land
- check: wave4_dialogs_smoke
- source: storage/mapedits-1227/ui-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Independent review 2026-12-27 · 149402229bf8 · Codex second

- reviewer: Codex second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: 149402229bf8
- verdict: land
- check: wave4_dialogs_smoke
- source: storage/mapedits-1227/ui-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Independent review 2026-12-27 · c6b9c6d573ab · Codex second

- reviewer: Codex second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: c6b9c6d573ab
- verdict: land
- check: wave4_dialogs_smoke
- source: storage/mapedits-1227/ui-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Independent review 2026-12-27 · 750c1c30595f · Codex second

- reviewer: Codex second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: 750c1c30595f
- verdict: land
- check: wave4_dialogs_smoke
- source: storage/mapedits-1227/ui-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Independent review 2026-12-27 · 5a67d108c166 · Codex second

- reviewer: Codex second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: 5a67d108c166
- verdict: land
- check: wave4_dialogs_smoke
- source: storage/mapedits-1227/ui-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Note 2026-12-27

User 2026-12-27: "Ok, keep them separate for right now" and "Land the changes, id sayz". Keep Communications and Field Intel separate. User has seen the corrected preview and requests landing.
