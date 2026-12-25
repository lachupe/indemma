---
id: "PERF.220"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Standing still in Bree, light, kit.poll and explorer.pointer together take under 1 ms a frame on the laptop, against about 4.3 ms on 2026-12-25"}
topic_plan: "self"
fast_check: "smokes that count the work of settled frames, red on the old source"
deep_check: "the laptop's long-frame record standing in Bree, before and after"
implementers: ["Performance", "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40", "indemma-fixer-af85daff43dc7d0cb"]
landed: "df8f81d90cc4 2026-12-25"
landed_work: "df8f81d90cc4"
review: {"reviewer": "indemma-reviewer-a0f1724332347cde0", "day": "2026-12-25", "sha": "df8f81d90cc4", "verdict": "land", "check": ["door_over_zone_smoke", "sun_steps_smoke", "kit_load_smoke"], "remaining": "the measured number: light, kit.poll and explorer.pointer standing in Bree on the laptop, under 1 ms against about 4.3 ms", "source": "<storage>/perf/idle-frame-1225/review220.md; a fresh subagent started by the Performance session, entered by that session", "topic": {}, "recorded_by": "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40", "landed": "df8f81d90cc4 2026-12-25"}
stage: "live"
stage_note: "Missing to close: the rest of the work: the measured number: light, kit.poll and explorer.pointer standing in Bree on the laptop, under 1 ms against about 4.3 ms; the measured number \u00b7 planned: scenario \u00b7 Standing still in Bree, light, kit.poll and explorer.pointer together take under 1 ms a frame on the laptop, against about 4.3 ms on 2026-12-25"
---

# PERF.220 — Standing still, the lights, the model loader and the pointer's pick do their work again every frame
## Goal and scope

Request: the user, 2026-12-25: "on the laptop my issues were even entering the city the very first time. Everything lagged immensly."
Outcome: while nothing changed, the lights, the model loader's poll and the pointer's pick do not repeat their work, with
the same picture and behaviour. Not here: shader compiling (PERF.18), memory on entering Bree, the hover card, words (PERF.208).
Depends on: none.
Constraints: none beyond AGENTS.md.

Fact and owner: none; no fact is decided here.

## Acceptance

- In a settled scene the lights are not eased, gathered or worked out again; clouds still drift, and a flash, the clock,
  the weather and a room change show in the same frame as before.
- The model loader walks only models it may release, and its watch for late reads is spread over the frames.
- With a resting pointer and camera the pick runs at most ten times a second; an opened window or menu still ends the
  highlight in the same frame.

## Validation

Smokes that count the work of settled frames, red on the old source, and that each input's change still does the work.
Then the laptop's long-frame record standing in Bree, before and after.

## Decisions and evidence

- Laptop, build 220527f020, 242 over-cap frames standing in Bree: light 1.91 ms, kit.poll 1.40, explorer.pointer 0.97, of
  about 30 ms on the main thread. Only over-cap frames are recorded, so these are not averages of all frames.
- Read in the code, not measured: twice a second the loader walks every held model, kept ones included, and asks for 256
  file names in the same frame.

## Handoff / resume

Updated: 2026-12-25
Commit: none yet
Implemented: nothing yet
Validation: none yet
Next action: the fixer's three parts, then one fresh review
Blockers / unverified: the saving on the laptop

## Review and tests 2026-12-25

Fresh review at 5201aea4c4: FIX FIRST, no wrong behaviour in the lights or the loader; its findings are answered in df8f81d90c (<storage>/perf/idle-frame-1225/review220.md). door_over_zone, sun_steps, kit_load, lighting and weather smokes pass on the branch's diff over 42b4f158a1, because the rented machine does not hold current main's packs yet. Open: the landing gate on the branch's own tip, then light + kit.poll + explorer.pointer standing in Bree on the laptop, under 1 ms against about 4.3 ms. By day the gates close while the clock runs; at dawn, dusk and about a minute around moonrise and moonset the sky is worked out every frame as before.

## Independent review 2026-12-25 · df8f81d90cc4 · indemma-reviewer-a0f1724332347cde0

- reviewer: indemma-reviewer-a0f1724332347cde0
- day: 2026-12-25
- sha: df8f81d90cc4
- verdict: land
- check: door_over_zone_smoke, sun_steps_smoke, kit_load_smoke
- remaining: the measured number: light, kit.poll and explorer.pointer standing in Bree on the laptop, under 1 ms against about 4.3 ms
- source: <storage>/perf/idle-frame-1225/review220.md; a fresh subagent started by the Performance session, entered by that session
- recorded_by: bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40

## Review file 2026-12-25

The review and notes files under <storage>/perf/idle-frame-1225 went with <storage>/perf, deleted on the user's order on 2026-12-25. The recorded verdict (LAND), its judged commit, checks and what is left stand in this record.
