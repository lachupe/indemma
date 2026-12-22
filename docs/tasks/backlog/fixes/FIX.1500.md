---
id: "FIX.1500"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1500 — Laptop setting: drawn bushes fall to their coarsest shape about 8 m away, with huge flat leaves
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

NatureMeshes.with_lod_arrays() keys a drawn bush (Rustic_Bush_*, tussocks, thickets) by BUSH_LOD_ERROR (0.012 of its height times step), which assumes a 1 pixel level threshold. The light presets use 6 (DrawReach.LOD_PIXELS near). A bush that starts at its middle level therefore changes to its far level (about 24 cards of .78 size) at about 250 pixels of height instead of 42: a 1.4 m bush at about 8 m. Computed from the code, not seen yet. The user, 2026-12-22, on a laptop picture: "huge leafs. Plausible or a bug?" (a tree; see FEAT.728). Wanted: the switch at a stated number of real pixels on every preset, through the rule FEAT.728 makes for trees (lod_keys times the preset threshold), no second rule; Balanced and Full unchanged. Validation: far_levels_smoke with a check over the drawn bushes at every threshold; before/after picture on the Laptop preset, FPS in the same run as FEAT.728. Depends on FEAT.728 and FIX.1414 (same bushes, lands first).
