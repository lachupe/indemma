---
id: "FIX.2085"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"live": "Five minutes on another workspace: one stop, no crawl after it, drawing at once on return"}
worker_size: "small"
topic_plan: "self"
fast_check: "unseen_window_smoke"
deep_check: "Leave the game on another workspace for five minutes and count the held frames"
landed: "64c7f1508e63 2026-12-27"
track: "Bugfixing"
implementers: ["56caf2f3-55e4-4406-8164-a6a6b5dc681f", "Window and exit look"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1b3a1ecfb6bd", "verdict": "land", "check": ["unseen_window_smoke"], "remaining": "five live minutes on another workspace", "source": "storage/topics/bugfixing-1224b/review-independent-111.md", "landed": "64c7f1508e63 2026-12-27", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2085 — A hidden game window is taken for a seen one after a few seconds, so the game crawls at one frame a second again and again
## Goal and scope

Request: the user, 2026-12-27, about this play session: "Search for other bugs, problems, unnoticed things". Found by the study of the whole session; the user did not report it.
Outcome: a game whose window is hidden stops drawing once and stays stopped until it is seen; it does not go back to one frame a second in between.
Constraints: Drawing comes back at once with the keyboard, the pointer or a key (FIX.898). A window beside another one, without the keyboard but in sight, keeps drawing.

Fact and owner: window.unseen_draw, `src/runtime/render/unseen_window.gd:UnseenWindow`

## Acceptance

- With the game on another workspace for five minutes, the log has one "not seen" line, and after it only short probes, further and further apart up to one a minute.
- Text from MUME that arrives meanwhile is read at the full rate, never once a second.
- Back at the game, it draws at once.

## Validation

unseen_window_smoke with a probe whose first three frames go through and whose next are held; then five minutes on another workspace.

## Decisions and evidence

Laptop, 2026-12-27, 12:40 to 13:36 local time, code `049c22b380`. Files in `<storage>/perf/live-1227-position/`: the client log `indemma-2026-12-27-124049-145754.log`, the all-log `all-2026-12-27-125105.log`, the frame recorder `full/frames-recorded.jsonl`. Study: `<storage>/topics/session-study-1227/FINDINGS.md`.

- 55 stops in the run, 40 of them in play (after 12:51:46). 31 of those 40 were ended by "a probe drew 3 frames without waiting", 9 by the keyboard coming back. First in play at client log line 1477; an example of the cycle is 13:16:01 to 13:16:37 (from line 1674).
- Each time the next lines show the window still held: drawing resumes, 3 to 4 frames of 1.00 s follow, and it stops again, about every 13 seconds. In play the game was off for 311 s and crawled at one frame a second for a further 161 s.
- The window really was hidden as far as the data can tell: no typed command falls inside any stop, the keyboard was elsewhere, and the presents were held for exactly one second.
- What it cost: 13:09:18 to 13:09:22, led through some ten rooms while the game handled MUME's text once a second; "output to screen p95 2877 ms" in the delay warnings.
- Read from the code: `UnseenWindow` (`src/runtime/render/unseen_window.gd`) takes three unheld frames as proof that the window is seen, and then resets the wait to one second, so its own rule of one held present a minute never comes about. That the frames pass because the display has given its buffers back after a pause of a few seconds is a guess.

## Handoff / resume

Updated: 2026-12-27
Commit: none
Implemented: nothing
Validation: none; found by reading logs and code, no test was run
Next action: measure or replay the case, then fix
Blockers / unverified: what is marked as read from the code or as a guess above

## Fix 2026-12-27

Fixed on fix/window-and-exit-1227 (89a8ca1a24, first commit), for the joint branch integration/client-fixes-1227. Cause: after a pause the display takes 4 to 5 frames into free buffers before it holds one for a second, so three quick frames proved nothing. A probe now needs 12 in a row; a hold among them doubles the wait, up to a minute. unseen_window_smoke fails on the old rule and passes now (rented machine). Still open: five minutes on another workspace on a real display.

## Independent review 2026-12-27 · 89a8ca1a2446 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 89a8ca1a2446
- verdict: land
- check: unseen_window_smoke
- remaining: five-minute check on another workspace on a real display
- source: <storage>/reviews-1227/review-window-and-exit.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-28 · 1b3a1ecfb6bd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1b3a1ecfb6bd
- verdict: land
- check: unseen_window_smoke
- remaining: five live minutes on another workspace
- source: storage/topics/bugfixing-1224b/review-independent-111.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
