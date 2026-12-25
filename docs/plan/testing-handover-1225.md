---
status: current
checked: 2026-12-25
---
# Testing: handover, 2026-12-25

[The track and its roadmap](testing-track.md). Session "Online testing".

## Done

The first round (2026-12-24) used `tools/play_server.py` on the stand-in MUME: the saved plans, `#createticket` and the
data program's picture question, Client Settings, the game windows, a 1280x720 screen and a reconnect. All of these are
on main:

| Ticket | What was wrong |
|---|---|
| FIX.1639 | the test tool could not press popup buttons, and a test session could upload a ticket to the real server |
| FIX.1643 | the client's messages showed nowhere; now in the Log and, the user's order, on a line above the bottom bars |
| FIX.1644 | an automatic command could take another command's reply |
| FIX.1645 | the guild window stayed on "refused — busy" |
| FIX.1646 | `#createticket`'s answer was not in the Log, and texts named menu entries that do not exist |
| FIX.1647 | after a reconnect the room header lost its id and copy button until a move |
| FIX.1648 | key names were cut off in the bindings table at 1280x720 |

Also found fine: the data program's choices, `#alias` and `#bind` in Client Settings, reset bindings and its backup,
Settings tabs, Skills, Character, Comms, group frames, vitals at 1600x900, dropped link and login again.

## Not verified

None of FIX.1643, 1645, 1647 and 1648 was played through in a live stand-in session after its fix; each passed its smokes
and the landing gate. FIX.1643 was never seen on screen (the user's screenshot stop of 2026-12-24). Its "a repeat is
logged again" check would also pass a dedup of consecutive lines, and no smoke covers that a position is told once.

## Next

Roadmap step 1. Nothing is in progress and no worktree or branch of this session is left open. Evidence of the first
round: `<storage>/play-testing-1224/findings.md`.

## Traps

- The windows plan needs a wait of 30 s after entry: the inventory is read about 11 s in, by design (FIX.714).
- Before picking up a ticket, check its owner: a second session had worked on FIX.1643 and FIX.1645 in parallel.
