---
id: "BAKE.217"
kind: "bake"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce measured edge time on representative inputs while preserving the ordered alternatives, all reads and resulting sides."}
topic_plan: "self"
fast_check: "tests/test_edges_land_if.py, tests/test_edges_per_room.py and tests/test_transform_edge_land.py with growing question sets"
deep_check: "Measure production question paths after BAKE.150. Compare complete edge records, read tokens, indexes and deletions cold and after a local change."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance height reduction"]
landed: "c29fd2658105 2026-12-27"
landed_work: "c29fd2658105"
review: {"reviewer": "review217", "model": "gpt-6.3-astra", "day": "2026-12-26", "sha": "c29fd2658105", "verdict": "land", "check": ["test_edges_land_if.py", "test_edges_per_room.py", "test_transform_edges.py", "test_transform_edge_land.py"], "measured": "1280 post-150 real records 6.611 to 6.322 CPU s. Independent sample of land entries 1.986 to 1.777 CPU s. 6970 pieces and 814 choices matched.", "remaining": "Package timing of steps 3 and 6e, separate peaks, complete output and dependency checks.", "source": "<storage>/topics/performance-laptop-1226/build345/review217.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "c29fd2658105 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.217 — Measure and remove repeated land alternatives within one edge after BAKE.150
## Goal and scope

The user asked “Go on, study 3, 4 and 5 in parallel” on 2026-12-26. Study 5 found repeated calls
within one edge's land alternatives. First measure their frequency after BAKE.150 on production
inputs. Keep `edge.land_if` in `bake/edges/land_if.py:entry` and preserve ADR 0461.

Consider reusing a result only inside a single entry when all the land answers it actually
consulted match. First prove that those observations determine the entire result and its reads.
Do not share across edges. Keep each no-land comparison and all question-growth checks.

## Acceptance

- Count calls, distinct questions and paths, growing question sets, repeated calls, skipped
  entries and time on actual inputs. Include entries without a stored alternative.
- Preserve discovery and order of questions, answers, side rows, error limits, reachable facts,
  read tokens and deletions. A newly asked question must still extend the search. Check mutable
  results and any side effects. Keep every doorway, wall and raised edge unchanged.
- Compare step 3 and downstream 6e elapsed time, CPU and peak memory on matching inputs.
  Stop at the profile if there is no repeatable net benefit after BAKE.150.

## Validation

Use tests/test_edges_land_if.py, tests/test_edges_per_room.py, tests/test_transform_edges.py
and tests/test_transform_edge_land.py. Compare all pieces, indexes and changed sets with a
cold run and a resumed one, a local door edit, a changed vote and a disappearing pair.

## Decisions and evidence

At BAKE.150 revision 52f70a8fd1, 15 small fixtures repeated 121 of 440 alternative evaluations.
The scratch replay matched ordered output and read tokens. Median fixture CPU fell from 0.253
to 0.216 s. Production frequency is unknown. A separate synthetic sort saved about 0.66 s.
Unchanged records with a compatible index already skip reindexing. See the Performance plan
and `storage/topics/performance-laptop-1226/study345/edge/report.md` on Arch.

## Handoff / resume

Study only. Check the first package containing BAKE.150 before deciding on implementation.

## Independent review 2026-12-26 · c29fd2658105 · review217

- reviewer: review217
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: c29fd2658105
- verdict: land
- check: test_edges_land_if.py, test_edges_per_room.py, test_transform_edges.py, test_transform_edge_land.py
- measured: 1280 post-150 real records 6.611 to 6.322 CPU s. Independent sample of land entries 1.986 to 1.777 CPU s. 6970 pieces and 814 choices matched.
- remaining: Package timing of steps 3 and 6e, separate peaks, complete output and dependency checks.
- source: <storage>/topics/performance-laptop-1226/build345/review217.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Implementation and post-150 real samples, 2026-12-26

At c29fd26581, 189 branch tests and 54 with the pending BAKE.150 edge changes passed. Of 1,973 remakes on a 2,048-record profile, 171 repeats were candidates after retaining all no-land checks. Warm CPU 6.611 to 6.322 s on 1,280 records with 6970 pieces and 814 downstream picks equal. Second sample entry CPU 1.986 to 1.777 s, same outputs and reads. Door, vote and deletion cases matched cold, resumed and edited index membership. Arch storage/topics/performance-laptop-1226/build345/217.md indexes evidence. Package to compare step 3 and 6e time, separate peaks and complete outputs.

## Note 2026-12-27

Step 3 redone for code: 101.2 s against 234.0 s the night before; the edges' pool 63.1 s on 4 workers, a worker's peak 894 MB. Step 6e: 23.8 s against 29.9 s. Source: <storage>/packages/nb2-1226 (tonight's bake, landed afe17b05de) against <storage>/packages/nb2256 (the bake of 2026-12-26), same machine. Not a controlled comparison: other changes landed in between and the inputs differ. Still open: which part of the gain is this ticket's, and identical output, were not separated on this package.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
