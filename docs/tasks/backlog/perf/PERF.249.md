---
id: "PERF.249"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Live session bugs"
verification: {"measurement": "on the laptop, a walk with step timers: link.read.room_contents under 5 ms, draw.minimap_parts median under 3 ms, same names and marks drawn"}
topic_plan: "self"
fast_check: "fixture_verbs_smoke, minimap_lines_smoke, minimap_smoke, inventory_smoke"
deep_check: "tools/minimap_probe.gd before and after, then the laptop walk"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs"]
stage: "in-progress"
branch: "perf/step-work-1227"
worktree: "step-work-1227"
assignment: {"session": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "name": "Live session bugs", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "step-work-1227", "branch": "perf/step-work-1227", "started": "2026-12-26T23:46:20Z"}
---

# PERF.249 — A step does no work twice: room contents, minimap labels and marks, HUD corners
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A room listing reads no data file again: two FixedObjects share one parsed items.json (fixture_verbs_smoke).
- The minimap writes the same names and marks as before, from those near the player only (minimap_lines_smoke, minimap_smoke).
- HUD corners: agreed with the Codex performance session first, then no work for a ground whose own rectangle did not change.
- In a walk on the laptop with step timers, link.read.room_contents is under 5 ms and draw.minimap_parts under 3 ms (median).

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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
