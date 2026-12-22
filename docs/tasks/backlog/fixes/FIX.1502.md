---
id: "FIX.1502"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1502 — Bushes of the ground cover are drawn in their coarsest shape even close up, on every graphics setting
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Finding 2026-12-22

Found by the second review of FIX.1500 by reading (F3), confirmed by Vegetation in cover_clutter.gd batch_of(); not seen in a picture yet. Four makers of MultiMeshes never set lod_bias: src/runtime/world/cover_clutter.gd:431, src/runtime/rooms/band_kit.gd:189, src/runtime/rooms/room_marks.gd:120, src/runtime/world/surround_cover.gd:75 (lines of fix/1500-bush-switch-1222). Godot does not see the scale of the instances inside a MultiMesh; FarLevels.bias_of(poses) exists for exactly that and other makers use it. The rustic bushes are about 0.07 m in their file and drawn about 20 times larger, so a 1.4 m bush changes level at 1,693 and 564 pixels of height (from the middle: 847) on Laptop, Balanced and Full alike: practically always its coarsest shape, some 24 big flat cards. Likely cause of the huge leaves the user saw close up (2026-12-22: "huge leafs. Plausible or a bug?"). Wanted: every maker of a plant MultiMesh gets its bias from one place, so that none can forget it, with a contract test that forbids the old way; no change for pieces without levels. This changes Balanced and Full too (finer bushes near, more triangles): count triangles in rooms 21662, 8778 and 117089 at zoom 21, 40, 110 and at eye height on all three settings, before and after, then pictures and FPS; the user looks before it lands. Related, only to be named there: bias_of() leaves instances smaller than their model at 1 (see FEAT.728 open finding). Depends on FIX.1500.
