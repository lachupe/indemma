---
id: "FIX.1959"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "closing_panel_smoke passes: each closing step moves the bar and names itself; every part that writes at the end is asked"}
topic_plan: "self"
fast_check: "closing_panel_smoke"
deep_check: "tools/quit_probe.gd --fast-exit=1 with the map"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs"]
landed: "6d4df1a08c35 2026-12-27"
landed_work: "6d4df1a08c35"
review: {"reviewer": "Independent reviewer (closing line)", "model": "opus", "day": "2026-12-27", "sha": "3b4ac19701", "verdict": "land", "check": ["closing_panel_smoke"], "remaining": "The laptop: the user's next close, its quit: lines within about 5 s and the closing line seen", "source": "subagent report to Live session bugs, 2026-12-27 04:00; first verdict HOLD at a3e35ae923, met by 3b4ac19701", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "landed": "6d4df1a08c35 2026-12-27"}
track: "Bugfixing"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1959 — Closing the game takes 25 s with no sign of progress: show a closing line, and end without taking the drawn world apart
## Goal and scope

Request: the user, 2026-12-26, laptop: "Add some kind of status bar for shutting down the game, right now it just hangs".
Outcome: a closing line ("Closing Indemma", a bar, the step's words) on screen from the close request to the end, and an end that no longer takes the drawn world apart first. Not in scope: the shader cache itself (PERF.225).
Constraints: FIX.190 (everything saved before the process ends without the free); the free path (headless, --verbose, INDEMMA_FREE_AT_EXIT=1, the first 15 s) keeps its teardown.

## Acceptance

- From the close request to the end the window shows the closing line; it is not minimized or frozen without words.
- On the laptop after a session in play the quit log ends within about 5 s, unless the shader warm-up is still keeping its pipelines (its own limit, 30 s, shown on the line).
- Command history, live capture, frame log, model history, shader walk and start record are written as before; the GPU monitor's process ends.

## Validation

closing_panel_smoke, io_queue_smoke, saved_store_smoke, live_capture_smoke, no_early_open_smoke, architecture_smoke; tools/quit_probe.gd with --fast-exit=1 (map loaded). Live: the user's next close on the laptop, read from the `quit:` lines of the game log.

## Decisions and evidence

- Laptop, three closes on 2026-12-26 (`quit:` lines): 10.6 s, 29.1 s and 25.2 s. 6.7, 24.7 and 21.0 s of them lie between "the writer closed" and the distant map's mark: the nodes under the playground leaving the tree one by one. 2.7 GB of the game was in swap during the last session, so each cached room had probably to be read back from disk (not measured apart). A further 3.3-3.7 s was the wait for the model reader. FIX.190 skipped the free, not the leaving.
- The window was minimized first (FIX.190), so nothing could show progress.
- Now a planned quit draws the line, waits for the shader warm-up, asks the six parts with work at the end (group QuitExit.LEAVERS), closes the writer and ends. Every write in play goes through IoQueue, so a background job cut short leaves no half file.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-27 · 3b4ac19701 · Independent reviewer (closing line)

- reviewer: Independent reviewer (closing line)
- model: opus
- day: 2026-12-27
- sha: 3b4ac19701
- verdict: land
- check: closing_panel_smoke
- remaining: The laptop: the user's next close, its quit: lines within about 5 s and the closing line seen
- source: subagent report to Live session bugs, 2026-12-27 04:00; first verdict HOLD at a3e35ae923, met by 3b4ac19701
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562

## Note 2026-12-27

Review 2026-12-27: HOLD at a3e35ae923 (two frames were drawn after the shader warm-up was taken down; a dimmed window could pass every step undrawn; a check read source text), all met at 3b4ac19701, verdict land. Merging with fix/shader-release-1226-c conflicts only in map_explorer.gd's close handler: keep this branch's side, drop the minimize block and that branch's early keeps_compiled() call. The order in map_explorer.gd has no test of its own. Open: the user's next close on the laptop.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
