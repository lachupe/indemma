---
id: "PERF.266"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "The save scope's longest main-thread time while finishing a save, before and after, on the same database"}
worker_size: "small"
topic_plan: "self"
fast_check: "mobs_smoke"
deep_check: "Long-frame log of ten minutes of play on the laptop: no save scope over 8 ms"
implementers: ["Freezes 1227", "c74bcfb7-954e-49a8-96a9-47c1a91ce4ab"]
landed: "c4088015f8c0 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "751323c1e8fa", "verdict": "land", "check": ["mobs_smoke", "play_updates_smoke"], "remaining": "ten minutes of play on the laptop (save scope <= 8 ms)", "source": "<storage>/reviews-1227/review-perf-freezes.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "c4088015f8c0 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.266 — Saving the mob database holds the game for 70 to 570 ms, some twenty times in 45 minutes of play
## Goal and scope

Request: the user, 2026-12-27, about this play session: "Search for other bugs, problems, unnoticed things". Found by the study of the whole session; the user did not report it.
Outcome: a save of what play learnt (creatures first, then items, exits and zone models) is never felt: taking in a finished write costs the main thread a few milliseconds. Not in scope: what is saved, how often, or the file format.
Constraints: PERF.252 (landed) took the JSON work out of a sighting; this is the save that follows. A save still survives a crash as now (SavedStore), and a rename still finds a creature by every name it was seen under.

Fact and owner: new: none; the owner is `MobDatabase` (`src/runtime/session/mob_database.gd`), its saves `SavedStore`

## Acceptance

- In ten minutes of play on the laptop with creatures around, no frame has a `save` scope over 8 ms.
- mobs_smoke still passes: names, aliases, assignments and a second client's entries are found after a save as before it.

## Validation

mobs_smoke, and a timing of finishing one save on the shipped database plus 70 own entries, before and after.

## Decisions and evidence

Laptop, 2026-12-27, 12:40 to 13:36 local time, code `049c22b380`. Files in `<storage>/perf/live-1227-position/`: the client log `indemma-2026-12-27-124049-145754.log`, the all-log `all-2026-12-27-125105.log`, the frame recorder `full/frames-recorded.jsonl`. Study: `<storage>/topics/session-study-1227/FINDINGS.md`.

- The recorder has 20 saves in play that held the main thread 70 to 574 ms, seven of them over 230 ms: 13:09:34 574, 13:35:17 494, 13:19:09 487, 13:12:28 331, 13:10:21 316, 13:27:11 283, 13:13:21 231. Client log lines 1604, 1661, 1664, 1686, 1723, 1737.
- It is processor work on the main thread, not waiting for the disk: at 13:12:28 "the main thread ran 349 ms, blocked 0 ms".
- The mob store is the heavy one: play.log names it alone at 13:12:28 (331 ms) and 13:19:08 (487 ms). Saves of the other stores without it cost 70 to 141 ms (13:09:43, 13:09:52, 13:12:15, 13:19:12).
- Read from the code, not measured by part: the write itself runs in the background, but `MobDatabase.finish_save()` (`src/runtime/session/mob_database.gd`) then runs on the main thread and rebuilds the whole name index (`reindex()`) over every shipped creature, although a save changes at most a few. `flush_notes()` and `take_in_own()` run there too. Measure the parts first.

## Handoff / resume

Updated: 2026-12-27
Commit: none
Implemented: nothing
Validation: none; found by reading logs and code, no test was run
Next action: measure or replay the case, then fix
Blockers / unverified: what is marked as read from the code or as a guess above

## Fix 2026-12-27

Fixed on perf/freezes-1227 @ 751323c1e8. Cause: each entry told to the sharing outbox parsed the 2.5 MB world manifest on the main thread; the name index was the small part. Rented machine, 70 own creatures, 8 new: 344 ms before, 0.43 ms after. mobs_smoke and play_updates_smoke pass. Left: ten minutes of play on the laptop.

## Independent review 2026-12-27 · 751323c1e8fa · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 751323c1e8fa
- verdict: land
- check: mobs_smoke, play_updates_smoke
- remaining: ten minutes of play on the laptop (save scope <= 8 ms)
- source: <storage>/reviews-1227/review-perf-freezes.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
