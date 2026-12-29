# 0601 — Quiet play drops to about 30 frames a second while the scene is missing something
Status: accepted
Date: 2026-12-29   Decided by: the user (points 1 to 3); the performance session (points 4 to 6)
Tags: perf, streaming   Tickets: PERF.308, PERF.309

## Evidence
- The user, 2026-12-29, asked whether waiting scenery may take up to 4 ms of a frame that is already slow: "This is actually not nice, we
  should lower the fps outselfs, to 30 or so and let the whole rest budget go into filling the scene". Then: "This should be automatic".
- The cause: online, a frame past its target gave late queues nothing for as long as it stayed slow. In one laptop session side tiles stood
  still for 40 minutes, until the connection closed (PERF.308).

## Decision
1. In quiet online play, while visible scenery is missing, a frame may last 33 ms and all it has left goes to the scene.
2. It is automatic: no setting, and the player's frame rate setting is neither changed nor shown differently. A lower cap stays.
3. Once nothing visible is missing the frame rate returns.
4. Walking keeps its 8 ms for scenery, so a step does not pull the frame rate down to 30 each time. Fights, enemies, typing, text and a
   backlog keep their small allowances at once.
5. A quiet frame that misses its own target anyway also aims at 33 ms, so rooms built ahead go on. They never lower the rate by themselves.
6. In quiet play the queue whose turn it is gets up to 2 ms even past the deadline. No queue that claims a turn can wait for good;
   four drawers do not claim one yet (PERF.309).

## Replaces
In ADR 0463: rule 10's "up to 20 ms within a 40 ms frame target" and "Uncapped play uses the preset's target" (now only while nothing is
missing and the target is met); rules 13 and 16 for quiet play (point 6). The rest of 0463 stands.

## Consequences
On a fast machine a standing view shows about 30 frames a second for the seconds it needs to fill.
