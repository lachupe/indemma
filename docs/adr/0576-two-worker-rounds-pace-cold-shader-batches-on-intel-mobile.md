# 0576 — Two worker rounds pace cold shader batches on Intel Mobile
Status: accepted
Date: 2026-12-28   Decided by: Shaders lead under the user's delegation, following the Performance trial
Tags: start-up, render, shaders, perf   Tickets: PERF.229, PERF.298

## Decision

Revises 0478 item 10 and 0561 item 4 only for pacing. On Intel adapters using Mobile with the hidden
background pass, use TWO_ROUNDS between light cold batches. Remove the trial environment switch.
Both priority markers run, then every worker must break off. Repeat with fresh markers. Unreadable
worker clocks retain STILL and its existing marker and timed settle rules. Confirmed warm starts retain
ONE_ROUND and their existing overlap. Leave every other device and mode unchanged.

Keep STILL before binding, after heavy kinds, after the last batch, before opening and in a cold tail.
Only a full checkpoint releases pending kinds to the interrupted-start note. Preserve stamp and cache
checks. A stalled second round can time out under CompileStall just as the first can. Neither counts as
success on timeout.

## Evidence and risk

See storage/topics/laptop-1228/RESULTS.md and run-0306 logs on ed06893ce5, Intel ARL Mobile, 1280×800.
One pair in fixed order. The original 101 waits included about 152 s of fixed quiet time. With 96 two-round
and three full waits the held pass went from 388.2 to 214.9 s, loading from 432.6 to 257.3 s and settling
from 621.7 to 437.3 s. Worst held frame excluding frame zero rose from 0.6 to 0.9 s. Both arms logged
12 play_compile, zero DRAW requests, errors or GPU hangs. The next warm start matched, covered all 448
kinds and loaded in 31.9 s against 32.8 and 33.8 s. The second arm began with 18.9 GB free against
12.3 GB and used less worker CPU. This pair does not isolate a 173 s saving.

A blocked compile may pause twice and overlap later batches. The rounds impose no hard memory bound.
Peak RSS rose from 6,870 to 6,903 MiB and maximum swap fell from 2,288 to 1,707 MiB. Of 49 waits below
250 ms, the first preceded a 1,666 MiB rise with zero pieces shown at either sample and 115,038 worker
CPU ms in the next 13,994 ms. For the other 48 the maximum next sampled increase was 24 MiB. Worker
CPU reached 10.11 times elapsed in a following wait, consistent with several active threads. Even with
13 consecutive short waits there was no sustained growth evident from these samples. They cannot exclude
brief peaks or a pileup under heavier pressure. Revisit this default if repeated runs show growing memory
or visible stalls. See storage/perf/cold-mobile-1228/memory.py and cold_rounds.txt.
