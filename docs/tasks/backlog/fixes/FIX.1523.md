---
id: "FIX.1523"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Shader"
verification: {"test": "tests/test_perf_tour.py refuses a late model read passed through perf_tour.sh's filter"}
topic_plan: "self"
fast_check: "tests/test_perf_tour.py"
deep_check: "one perf tour on the test machine whose log holds a late model read is refused"
review: {"reviewer": "fresh reviewer agent of the Shaders track (round 2)", "day": "2026-12-23", "sha": "5507cb2b0055", "verdict": "land", "check": ["test_perf_tour.py"], "remaining": "one real perf tour on the test machine", "source": "storage/topics/shaders-1221/batch-1223-review.md", "topic": {}, "recorded_by": "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"}
implementers: ["Shader", "a0f3e61f-8aa3-52d3-afe6-f36ffda03312", "mume-14"]
stage: "handed-over"
branch: "land/shaders-nobake-1223@24950b19b045ca0068cf96bba6973af3fcba9dbd"
worktree: "mume3d-counter-land"
stage_note: "PLEASE LAND sent 2026-12-23 11:30, no bake; gate 9 of 9"
assignment: {"session": "a0f3e61f-8aa3-52d3-afe6-f36ffda03312", "name": "Shader", "machine": "archalpha", "worktree": "mume3d-counter-land", "branch": "land/shaders-nobake-1223@24950b19b045ca0068cf96bba6973af3fcba9dbd", "started": "2026-12-23T10:27:20Z"}
---

# FIX.1523 — A model read after Play never fails a tour: perf_tour.sh keeps a hand list of line kinds that leaves out MODELS_LATE
## Goal and scope

Request: found by PERF.18 review r1 (2026-12-22, <storage>/topics/shaders-1221/18-review-r1.md) and checked by the Shaders
track lead: tools/perf_tour.sh:81 copies only `ENV|START|PRESET|STAMP|TOUR|TOUR_LAND` lines into tour.txt, while
`perf_tour.py add` refuses a run on the `MODELS_LATE` line (tools/perf_tour.py:66, printed by tools/perf_tour.gd:72). So the
refusal that FIX.1198 / PERF.127 made (56496e7b81, 2026-12-17: "every model read after Play counted and failing a tour") never
fires through the script; it fires only when `add` is fed a raw log.
Outcome: one owner of the tour's line kinds (perf_tour.py names the kinds it reads, or reads the whole log), the shell's hand
list deleted, so a line `add` reads can never be filtered out before it.
Depends on: none. PERF.18 (branch perf/18-counter-1222) adds `TOUR_WARM` to the same grep line: whichever lands second takes
the one owner.
Constraints: AGENTS.md principle 1 (one owner, the old path deleted); tests guard rules, not file text.

Fact and owner: the tour's red rules, tools/perf_tour.py (`add`).

## Acceptance

- A tour whose log holds `MODELS_LATE ... read_after_play=N` with N > 0 is refused by `perf_tour.py add` when run through
  tools/perf_tour.sh, as it is when `add` reads the raw log.
- No second list of line kinds remains in tools/perf_tour.sh.

## Validation

Fast: tests/test_perf_tour.py (a log with a late model read, through the script's filter and `add`, is refused; one with
read_after_play=0 is kept). Deep: one perf tour on the test machine whose log holds a late model read is refused.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from PERF.18 review r1's finding.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-23 · 5507cb2b0055 · fresh reviewer agent of the Shaders track (round 2)

- reviewer: fresh reviewer agent of the Shaders track (round 2)
- day: 2026-12-23
- sha: 5507cb2b0055
- verdict: land
- check: test_perf_tour.py
- remaining: one real perf tour on the test machine
- source: storage/topics/shaders-1221/batch-1223-review.md
- recorded_by: a0f3e61f-8aa3-52d3-afe6-f36ffda03312
