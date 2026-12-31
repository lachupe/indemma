---
id: "FEAT.847"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "UX/UI improvements"
verification: {"scenario": "Every wizard page names only keys, commands and clicks that work as written, and its picture shows the game of today"}
topic_plan: "self"
fast_check: "test_guide_keys"
deep_check: "landing gate"
track: "UX & UI"
stage: "in-progress"
branch: "feat/847-guide-column-1230"
worktree: "mume3d-guide-column-1230"
stage_note: "remaining: a page for the right-hand column, fact check; texts and pictures landed 12-30 in 4ce98f2719"
assignment: {"session": "46d34696-f2b1-5ba7-8bc7-c8618efef713", "name": "UX/UI improvements", "machine": "archalpha", "worktree": "mume3d-guide-column-1230", "branch": "feat/847-guide-column-1230", "started": "2026-12-30T20:17:43Z"}
implementers: ["46d34696-f2b1-5ba7-8bc7-c8618efef713", "UX/UI improvements"]
review: {"reviewer": "independent reviewer (fresh context)", "day": "2026-12-31", "sha": "af4cecf806bc", "verdict": "land", "check": ["test_guide_keys.py", "guide_smoke"], "source": "<storage>/topics/guide-column-1230/review.md", "topic": {}, "recorded_by": "46d34696-f2b1-5ba7-8bc7-c8618efef713"}
---

# FEAT.847 — Bring the first-run wizard in line with the game: texts, keys, aliases, clicks and pictures
## Goal and scope

Request: the user, 2026-12-28 (exact words): "We did not update the wizard though! Please, take a quick look at texts, bindings mentioned, alises etc. Check if things are still aligned. For example clicks and screenshots. Do this likely after most things of today land"
Outcome: every page of the first-run guide says and shows what the game does today. A quick pass: no new pages beyond the toolbox column, no new page order, no change to which pages a new player must read (those questions of 2026-12-25 still wait on the user).
Scope: the first-run guide (`data/guide/pages.json`, pictures `assets/guide/*.webp`, made by `tools/guide_render.py`). Check every text, key, `#` command and alias against the shipped `data/config/system/keys.txt` and the code on main; renew every picture that shows something old. Start after the landings of 2026-12-28, on one main commit.
Constraints: ADR 0574 (clicks), ADR 0556 (shipped keys). Earlier audit and picture pipeline: `<storage>/guide-update/HANDOVER.md` and `PLAN.md`, 2026-12-25; recheck their claims against main.

## Acceptance

- Every key, `#` command, alias and click a page names works as written with the shipped configuration.
- Every picture shows today's clicks, buttons and panels; `click_on_anyone` shows left examine, right target, double click label.
- `the_action_panel` names only buttons the bar offers, and a page names the toolbox column.

## Validation

`tests/test_guide_keys.py`; a capture of each changed page, looked at before hand-over.

## Decisions and evidence

Seen on a first read of the pages, 2026-12-28 (against the branches of FEAT.797, 798, 801, not yet on main):
- `click_on_anyone`: words changed by FEAT.797, the picture still shows the old clicks.
- `the_action_panel`: names Close, Lock and Flee; the bar offers Open, Unlock, Pick, Call or Say open at a shut door, and Rescue and Escape in a fight.
- No page names the toolbox column (Who, Where, Whois, Comms, Maps, Weather ...; FEAT.801, FEAT.832).
- To check: the stat corner and own status card (FEAT.812, FIX.2123), "Loot lies on the ground to be clicked" against the picture's "click loot to pick it up", group cards.

## Handoff / resume

Updated: 2026-12-28 (Europe/Berlin)
Next action: wait for the landings of 2026-12-28, then read all pages against main.
Blockers / unverified: FEAT.797, 798, 801, 812 not on main at 02:09.

## State 2026-12-30

Commit 4ce98f2719 (on main) re-made every page's picture from today's game and corrected the texts, the action panel page among them. Still missing: no page names the right-hand column. The remaining work is that page, with the War button of FEAT.918, and a recheck of the texts against main.

## Independent review 2026-12-31 · af4cecf806bc · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- day: 2026-12-31
- sha: af4cecf806bc
- verdict: land
- check: test_guide_keys.py, guide_smoke
- source: <storage>/topics/guide-column-1230/review.md
- recorded_by: 46d34696-f2b1-5ba7-8bc7-c8618efef713
