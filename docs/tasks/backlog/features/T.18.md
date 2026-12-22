---
id: "T.18"
kind: "feature"
status: "superseded"
priority: "P1"
area: "tests/tooling"
legacy_id: "T.18"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5794-5840"
closed: "2026-10-29"
---

# T.18 Reliable gates and cheaper geometry verification

## Current triage

Testing infrastructure shipped, but result cache dependency recording/reliability and old red diagnostics remain. Current setup-review item1 fixes prevent false-green acceptance; preserve thermal/quick-gate policies. Runner completeness, Python tooling cache inputs and shell/Python syntax are fixed by this integration; remaining fixture, explicit fast-map routing and verifier health work stays open.

Evidence: ["TODO.md:5794 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5794–5840

- **T.18 The tests as they stand on the desktop (2026-10-08)** (F H · U H · I H · C M) *the coordinator on the Arch
  desktop; archive: handovers/handover-2026-10-08/desktop.md (git tag docs-archive-2026-10-21), archive: perf/desktop-test-times-2026-10-08.md (git tag docs-archive-2026-10-21)*. The scheme (CLAUDE.md,
  "How to run and verify"): a session runs `tools/quick_gate.sh` and hands over; the coordinator lands with
  `tools/land.sh --gate`; `tools/verifier.sh` has run on the desktop since 2026-10-08 01:43 (six slots,
  `GODOT_SLOT_STAGGER=0`), takes a head in minutes and named the landing that broke architecture_smoke within twenty
  minutes; a full run (`tests/run_all.sh --tier=all --no-cache`) is by hand. The last one, on 22f68653: **279 of 280
  in 1,835 s (about 31 min)**. The two tests the item T.x of 2026-10-07 listed as failing are green (buildings_smoke since FIX.85, 397f94b8;
  instance_cache_smoke since 7b3c6f8f, with `timeout=1200`). Open:
  - **`reach_preload_smoke` holds 70 % where it held 90** (b245ad85; the user, 2026-10-08: "I guess reduce the
    threshold?"). "What the window wants at the room arrived in stands" is 74-80 % at the median (67-68 before
    7b3c6f8f; 93-100 before R.3 P3; 100 on 17452f56 of 2026-10-02 on this machine). Bisected: the soil skirt of R.3 P3
    (c4ad2bfa) made a room about 5 ms dearer on the main thread (the fill 17.8 ms a room against 14.2). 70 holds
    today's state against getting worse; put the 90 back when P.15's last 3-4 ms a room are gone. On a fast walk the
    difference shows as rooms not yet standing when the body arrives. With this every test was green on b245ad85
    (279 of 280 in the full run of 22f68653, and this one alone).
  - **Its "least" check is printed, not held** (branch test-process, 2026-10-08): the load is read now (one
    `machine_load()` in tests/test_support.gd for the three tests that had a copy; reach_preload's read
    /proc/loadavg with `get_as_text()`, which gives nothing for a proc file, so the check had never run on any
    machine). The least is 3 % today (59-62 % on 17452f56), so holding 40 would be a second red check for the cost the
    median's 70 stands for: the line says `TODO P.15, not held`. Hold `ready[0] >= 40.0` on a quiet machine again
    when the readiness is back at 90.
  - **The verifier on the desktop runs the whole map tier** once the coordinator installs `.git/verifier/config`
    (`jobs`, `map = whole`, `stagger = 0`; tools/verifier.sh's header) and restarts it (branch test-process,
    2026-10-08): every non-serial map test at every head, the serial ones when no newer head waits and at every
    third at least, a report the moment a test is red twice, a `red/` file for every red test, and a verdict that
    counts what ran. Left: a real pass's time on the desktop and whether `jobs = 6` with one slot left free keeps the
    gates near 30 s; the confirming run of a red test goes beside the pass, so a test that only fails under load is
    said so only after one more run alone; `python_unittests` holds wall-clock deadlines and may go red beside six
    Godots; sessions killed with -9 leave their Godots running in the verifier's worktree.
  - **Errors after a test's verdict** (the same branch): a SCRIPT ERROR logged in a shared Godot while a test's nodes
    are freed and its timers run out fails that test, and its plain ERROR lines are counted (`errors=N`). Left: six
    fast tests log `Lambda capture at index N was freed` after their verdict (room_card_smoke 31 of them; ghost_look,
    friends_fight and keeper_card 2 each; creatures and far_ways 1; a full fast run of 2026-10-08): a timer or tween
    that outlives the node its lambda captured, each to be read in the game's code (does the callback outlive its
    node in play too?). Not looked into: plain ERRORs fail nothing.
  - **The verifier records no dependency list on the desktop.** Each of its five recording passes of 2026-10-08 ends
    "now fine-keyed: 0; failed under the tracer:" followed by every test it tried (149 of 149, then 169, 172, 174,
    166), each pass over in under ten seconds (`.git/verifier/verifier.log`). `strace`, which the recording runs the
    engine under, is not installed on this machine (`which strace` finds none): the likely cause, not confirmed by
    installing it. Until it records, every test keeps the coarse key (the whole tree), so a landing re-runs more
    than it need; the tests themselves are green outside the tracer. Whether some tests also fail under a working
    tracer (timing checks under strace) is not known here.
  - `world_surface_smoke`'s `AWAITING_BAKE` list (four areas, B.6) and elevation_smoke's and ledge_smoke's counts
    change with the next bake or applied place.
  - No nightly run is set up: the full runs of 2026-10-08 were started by hand (T.17b). With the verifier's
    `map = whole` the desktop needs none for the map tier; the capture tier (geo_tool_smoke@render since 2026-10-08)
    stays on request.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18)
