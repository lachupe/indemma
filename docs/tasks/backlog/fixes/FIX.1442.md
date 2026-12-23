---
id: "FIX.1442"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "FIX.1442, 1446: const table, damaged game files"
verification: {"scenario": "MapInfoGlyphs.shape() gives parts for every kind the map info names and no read-only error"}
topic_plan: "self"
fast_check: "tests/map_info_glyphs_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "Fresh Opus reviewer", "model": "opus", "day": "2026-12-23", "sha": "c9e9a715a46f", "verdict": "land", "check": ["map_info_glyphs_smoke"], "source": "storage/topics/stabilize-1223/review-1442-1446.md", "topic": {}, "recorded_by": "862c21b6-ee0a-4aad-bbcc-c475b95e7ddd"}
implementers: ["862c21b6-ee0a-4aad-bbcc-c475b95e7ddd", "FIX.1442, 1446: const table, damaged game files", "fix-1534-drag"]
stage: "handed-over"
branch: "fix/1442-1446-client-1223@c9e9a715a4"
worktree: "strange-wright-b66be2"
stage_note: "ready for coordinator; needs the bake after tonight's (8f, 8g, 8t)"
assignment: {"session": "862c21b6-ee0a-4aad-bbcc-c475b95e7ddd", "name": "FIX.1442, 1446: const table, damaged game files", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "strange-wright-b66be2", "branch": "fix/1442-1446-client-1223@c9e9a715a4", "started": "2026-12-23T19:27:50Z"}
---

# FIX.1442 — map_info_glyphs fills a const dictionary, which is read-only at run time
## Goal and scope

Request: found by Client, 2026-12-22, by reading (note below)
Outcome: every Map info glyph has its parts at run time; no const container is filled in place. The look of the glyphs does not change
Depends on: none
Constraints: ARCH.27 (no static var)

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `MapInfoGlyphs.shape()` gives parts for every note, herb, mob, load and room kind, twice in a row, with no read-only error.
- The parts are the ones `_make_shapes()` described before.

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

## Note 2026-12-22

Found by Client, 2026-12-22, by reading; not run. src/runtime/hud/map_info_glyphs.gd:70 declares const _SHAPES: Dictionary = {} and shape() (line 239) fills it with merge(). A const container is read-only at run time: the same pattern in the client events broke with 'Dictionary is in read-only state' (FEAT.541), so shape() gives no parts and an error on every call. Only tools/map_info_sheet.gd calls it as far as seen. Outcome: the shapes are held by an instance or a const table written out, no static var (ARCH.27).

## Note 2026-12-23

Cause: a const Dictionary filled at run time is read-only, so shape() had no parts. Fix: shape() builds the one kind asked for (a match), the shapes unchanged; tests/map_info_glyphs_smoke.gd.

## Independent review 2026-12-23 · 57b682268c0b · Fresh Opus reviewer

- reviewer: Fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: 57b682268c0b
- verdict: land
- check: map_info_glyphs_smoke
- source: storage/topics/stabilize-1223/review-1442-1446.md
- recorded_by: 862c21b6-ee0a-4aad-bbcc-c475b95e7ddd

## Independent review 2026-12-23 · c9e9a715a46f · Fresh Opus reviewer

- reviewer: Fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: c9e9a715a46f
- verdict: land
- check: map_info_glyphs_smoke
- source: storage/topics/stabilize-1223/review-1442-1446.md
- recorded_by: 862c21b6-ee0a-4aad-bbcc-c475b95e7ddd
