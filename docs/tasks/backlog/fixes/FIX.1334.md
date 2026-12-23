---
id: "FIX.1334"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The player's cache, stamp and start record are unchanged after a drawn tool run"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "tests/test_tool_user.py"
deep_check: "One drawn animation lab run with checksums before and after"
landed: "42590325faf6 2026-12-22"
landed_work: "af0b7d0aa386"
implementers: ["Performance", "b14c3282-4367-48a0-b439-d38e65fc583f"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_tool_user.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "42590325faf6 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1334 — A drawn tool run overwrites the player's compiled shaders, warm-up stamp and start record

## Goal and scope

Request: the user, 2026-12-21: "Look for stutters, problems with rendering, problems with fetching and caching." and "We need to improve performance".
Found: `run.sh` gives tests a `user://` of their own, but a drawn tool (`--script` without `--headless`: the animation lab,
the demo studio, captures by hand) shares the player's. Godot keeps one pipeline cache file per renderer and GPU there. A tool
that starts with a cache the driver refuses writes its own small one over it at its end.
Evidence on the test machine: the player's Forward+ cache was 114.4 MB when the warm-up stamped it (2026-12-20 18:36) and
4.8 MB from 20:20:25.28; the animation lab's log ends 20:20:25.08. The next start answers `pipeline_shrank` and holds the
whole pass (110 to 183 s in the four starts logged 2026-12-17 to 2026-12-20). The stamp and `start_record.json` were shared
the same way: a tool killed while loading counts as the player's failed start (StartLadder).
Out of scope: why the driver's pipelineCacheUUID has two values on the same GPU and driver (Shaders track, step 3), and any
change in ShaderWarmup.

## Acceptance

- After a drawn tool run the player's `vulkan/`, `warm_up_stamp.json` and `start_record.json` are byte for byte what they were.
- The tool still reads the player's settings, profiles and shader cache, and what it writes into the player's folders arrives there.
- What a tool saved is never lost by a later run.
- Tests, headless runs, imports, the game itself and a caller's own `XDG_DATA_HOME` behave as before.

## Validation

- Fast: `tests/test_tool_user.py`.
- Deep: one drawn animation lab run; compare checksums of the three before and after.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Drawn run on the graphics card, 2026-12-22

Proven on arch, RTX 3060 Ti, Forward+, branch af0b7d0aa3: ./run.sh --script tools/animation_lab.gd with pictures, in a headless cage, XDG_DATA_HOME unset. The player's four pipeline caches, warm_up_stamp.json and start_record.json: same checksum and same date before and after. The lab wrote its own cache in the tool data folder (4,805,005 bytes), byte for byte the file that had replaced the player's on 2026-12-20, so the lab was the cause. One run. Evidence: <storage>/perf/audit-1221/fix1334-nvidia (run.sh, player.before, player.after, own.after, godot.log). Nothing owed but the landing.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_tool_user.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
