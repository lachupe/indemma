---
id: "PERF.249"
kind: "perf"
status: "done"
priority: "P1"
track: "Hardening"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "on the laptop, a walk with step timers: link.read.room_contents under 5 ms, draw.minimap_parts median under 3 ms, same names and marks drawn"}
topic_plan: "self"
fast_check: "fixture_verbs_smoke, minimap_lines_smoke, minimap_smoke, inventory_smoke"
deep_check: "tools/minimap_probe.gd before and after, then the laptop walk"
review: {"reviewer": "Independent reviewer (step work)", "model": "opus", "day": "2026-12-27", "sha": "663001a28d", "verdict": "land", "check": ["hud_corners_smoke", "minimap_lines_smoke", "fixture_verbs_smoke"], "remaining": "The user's walk on the laptop with step timers: link.read.room_contents under 5 ms, draw.minimap_parts median under 3 ms", "source": "subagent report to Live session bugs, 2026-12-27 04:00", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562"}
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# PERF.249 — A step does no work twice: room contents, minimap labels and marks, HUD corners
## Goal and scope

Request: the user, 2026-12-27: "Why does minimap redraw take 8ms? it should be literally, move the image, place the pointer, isn't it? / Room content processing, mobs processing -> has to be improved, cached, sped up." and on the HUD corners: "align with codex performance session. This is too much".
Outcome: a step reads no items file again, looks only at names, marks and entrances near the player, and shades a HUD corner only when it changed. Not in scope: the crowd (PERF.205), the target bar and HUD list (PERF.250, PERF.251), live capture and door state (the Codex performance session).
Constraints: the picture stays the same; per-ground cached geometry was agreed with the Codex performance session (board, df30c40add2f).

## Acceptance

- A room listing reads no data file again: two FixedObjects share one parsed items.json (fixture_verbs_smoke).
- The minimap writes the same names and marks as before, from those near the player only (minimap_lines_smoke, minimap_smoke).
- HUD corners: agreed with the Codex performance session first, then no work for a ground whose own rectangle did not change.
- In a walk on the laptop with step timers, link.read.room_contents is under 5 ms and draw.minimap_parts under 3 ms (median).

## Validation

fixture_verbs_smoke, inventory_smoke, minimap_lines_smoke, minimap_smoke, hud_corners_smoke. Offline on the rented desktop, before and after: names 0.71 to 0.1 ms, marks 0.46 to 0.015, entrances 2.24 to 0.02, marks redraw 1.77 to 0.09; corner shading about 4 times faster at the same alpha. The laptop walk (last acceptance line) is open until the user walks.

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

## Note 2026-12-27

Built on perf/step-work-1227: (1) fbbcc72d4c, FixedObjects shares one parsed items.json; inventory.gd made a new reader, and parsed 830 KB, at every room listing. (2) 619c12c832, minimap names and marks looked up by 32-cell squares near the player. HUD corners: asked Codex 01a2af9c (board 719d70b0d517), nothing changed before its answer. Not measured in the game yet.

## Note 2026-12-27

Tip 8df3a122b3, gate PASSED (5 of 5). Codex gave me the HUD corners too (board df30c40add2f). Measured on the rented desktop: minimap marks 1.77 to 0.09 ms a redraw (entrances were the largest part, 2.24 to 0.02); a corner ground's shading about 4 times faster, same alpha at every point (hud_corners_smoke), and only grounds that changed are shaded. Not measured on the laptop yet. Left: minimap tiles 2-3 ms when drawn anew, session work, crowd (PERF.205). Trial: probe/step-timers-1226 @ 361d1555ef, tests queued.

## Independent review 2026-12-27 · 663001a28d · Independent reviewer (step work)

- reviewer: Independent reviewer (step work)
- model: opus
- day: 2026-12-27
- sha: 663001a28d
- verdict: land
- check: hud_corners_smoke, minimap_lines_smoke, fixture_verbs_smoke
- remaining: The user's walk on the laptop with step timers: link.read.room_contents under 5 ms, draw.minimap_parts median under 3 ms
- source: subagent report to Live session bugs, 2026-12-27 04:00
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562

## Audit against git 2026-12-27

Checked against git: 663001a28d (perf/step-work-1227) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Live session bugs, who can pick it up again for what is left. Its last stage note was: ready for coordinator, no bake

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
