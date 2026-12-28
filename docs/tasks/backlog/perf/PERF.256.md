---
id: "PERF.256"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Measure work before and after the change with identical outputs and no stale state."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Focused regression tests comparing results and work counts."
deep_check: "Compare the same online route and exclusive frame timings on the laptop."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
landed: "a5c539a9d770 2026-12-27"
landed_work: "7c17fecf460f"
review: {"reviewer": "review256", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "7c17fecf460f", "verdict": "land", "check": ["player_sounds_smoke", "profiles_smoke", "input_layer_smoke", "minimap_lines_smoke"], "measured": "Closed reader regression fixed in test fixture. Shared run on Arch passed, 32 selections and reads had 64 probes cached, 0 kept and 64 after close.", "remaining": "Online laptop effect unmeasured.", "source": "<storage>/topics/runtime-review-1227/review256.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "a5c539a9d770 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.256 — Reuse held audio resources before probing recordings during play
## Goal and scope

The user, 2026-12-27, after the runtime review, “Oh, continue with all of that. looks like you found some of the problems.
Keep the C++ option in mind.”

SoundEngine and KitLoad owns this work. Reuse held recordings before repeating availability checks. Preserve external file checks, missing sound fallback and playback. Keep hearing and graph semantics intact.

## Acceptance

- Compare outputs before and after the change, including invalidation cases.
- Demonstrate a reduction in repeated work. Consider native code for remaining measured computation.

## Validation

Audio smoke tests and a count of availability checks on held recordings. Check whole-frame timing on a subsequent laptop walk.

## Decisions and evidence

Audio beds or points reached 4 ms on 10 of 33 step frames. See the online room entry section of docs/plan/performance-track.md.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-27 · a5c539a9d770 · review256

- reviewer: review256
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: a5c539a9d770
- verdict: land
- check: player_sounds_smoke
- measured: 32 selections and reads on Arch took 64 probes cached, 0 kept, 64 after close. Same stream and queued arrival order passed.
- remaining: Online laptop effect unmeasured.
- source: <storage>/topics/runtime-review-1227/review256.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Independent review 2026-12-27 · 7c17fecf460f · review256

- reviewer: review256
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: 7c17fecf460f
- verdict: land
- check: player_sounds_smoke, profiles_smoke, input_layer_smoke, minimap_lines_smoke
- measured: Closed reader regression fixed in test fixture. Shared run on Arch passed, 32 selections and reads had 64 probes cached, 0 kept and 64 after close.
- remaining: Online laptop effect unmeasured.
- source: <storage>/topics/runtime-review-1227/review256.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
