---
id: "PERF.215"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Login with a Discovery profile on the laptop holds no frame over 250 ms"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "timing scopes inside refresh_discovery_now and before.other name every part over 50 ms"
deep_check: "the arrival probe before and after on one machine; the laptop's next login"
implementers: ["d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "mume-04"]
landed: "aa58bf14e632 2026-12-31"
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# PERF.215 — Taking a Discovery profile at login holds one frame for 4 to 8 s (discovery refresh and before.other)
## Goal and scope

Request: the user, 2026-12-30: "Study performance tickets, categorize, pick the most important and work on them one by one". Filed earlier
from the laptop's long-frame log.
Outcome: taking a Discovery profile at login, or a refresh of what is discovered, holds no long frame.
Not here: the walls built under the body in the same arrival (PERF.205); packages and the Log (PERF.307).
Constraints: ADR 0463 (commands and text first in every frame). The same rooms, walls, doors and minimap are drawn as before.

Evidence, laptop, real play of 2026-12-29 (`<storage>/topics/laptop-1228/slow-build-1229/indemma-*.log`, own time of the scope `discovery`):

| Local time | Frame | `discovery` | Other large parts |
|---|---:|---:|---|
| 13:47:40 | 2,725 ms | 805 ms | side_draw.under_body 617 |
| 15:05:34 | 6,008 ms | 2,582 ms | map_filler 867, side_draw.under_body 739, before.other 695, disk wait 1,876 |
| 15:39:38 | 2,238 ms | 824 ms | side_draw.under_body 597 |
| 16:17:06 | 3,418 ms | 1,445 ms | before.other 1,699, disk wait 1,188 |

## Acceptance

- Login with a Discovery profile into Bree: the scope `discovery` holds under 50 ms in any one frame, in a headless run before and after.
- Every part of the refresh over 50 ms is named by a timing scope.
- The rooms, walls, doors and minimap squares drawn after the refresh has finished are the same as before the change.

## Validation

`discovery` smokes named by `tools/pick_tests.py` for the changed files; the arrival probe before and after on one machine. The laptop's
next login reads the drawn figure.

## Decisions and evidence

- 2026-12-30: picked up with PERF.205's walls, one after the other; both fall in the same arrival frames.

## Handoff / resume

Updated: 2026-12-30 CET
Next action: name the parts of the refresh with the arrival probe

## Note 2026-12-30

Branch perf/215-discovery-refresh-1230 @ 058f9af7c1, handed over 2026-12-30. Cause: every Discovery refresh worked out all house plans again, though they do not depend on what is discovered, and built every house round the body in one frame. Now the plans stand while the map, layout, land, sides and edges do; houses wait for the window's frames; thrown-away tables are cleared on a worker. Headless on the loaded rented machine, one run each: the refresh 1749 to 230 ms, the login frame 2890 to 1475 ms, a repeated refresh 810 to 182 ms. 15797 lines of what is drawn: none differ (minimap: the first 6000 squares). Not met: no frame over 250 ms. Left in the login frame: side_draw.under_body 666 ms (PERF.205, first arrival), step.bounds 327, step.surround 111, entrances 51 and the refresh's own 47. Not done: timing scopes for every part over 50 ms. No drawn login on the laptop yet. Possible follow-up from the review: LocalSpaces.resync_spaces() still builds every waiting house at once when a way is learned meanwhile (as main does).

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
