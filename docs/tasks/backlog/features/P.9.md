---
id: "P.9"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.9"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4811-4851"
closed: "2026-10-29"
---

# P.9 A cache on disk (B6)

## Current triage

Plan bake gain was void with empty bands and ~0-10% after correction; user bake-vs-other-work question remains. Avoid treating old30% as result.

Evidence: ["TODO.md:4811 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4811–4851

- **P.9 A cache on disk (B6)** (F M · U L · I L · C L), keyed by `MapCatalogue.source_hash`. Only
  after P.1 and P.3, and possibly unnecessary.
  - **First measurement, 2026-10-09** (`tools/bake_probe.gd`, headless, 30 rooms round Bree 117089, the
    ThinkPad): a room built whole on the main thread (`rebuild_rooms()`) median 32 ms (mean 45, max 199); the same
    room packed as a PackedScene, saved as a compressed .scn, loaded 3.2 ms and instantiated 0.4 ms: about 9x
    cheaper. But a room's file is 300-800 KB (median 298, mean 336; its code-built meshes are embedded), so the whole
    map of about 30,000 rooms would be some 10 GB: not shippable as it is. Not measured: the GPU upload (headless),
    the room's own state that a file does not keep (fading lists, lids, soil shared with its neighbours), a second
    place (the probe's `field` view did not move off Bree). Next, if wanted: what the 300 KB is made of (meshes
    shared between rooms saved once, arrays without the scene), and a cache filled as rooms are visited instead of a
    bake of the whole map.
  - **The POC, 2026-10-09 (9806bda5):** not rooms but their RoomPlans plans (bands' bodies, floor arrays) baked for
    the whole map (`tools/bake_rooms.gd`, src/runtime/rooms/room_bake.gd; read with `-- --bake=DIR`): 22,244 files, 147 MB,
    32 min; plans made live match their bake (47 checked, 0 differ). An Old Forest room 66 -> 43 ms median, 88 -> 72
    mean: a third, since the bands' setup and walls (38 ms), the tail (14) and the ground's growth (9) are still built.
    The test release mume3d-release-2026-10-09-9806bda5 waits for the user's run with and without it. More gain needs
    those parts baked too (they make nodes, so: their results as data, as the plans are).
    **The user's runs, 2026-10-09 (release 9806bda5, a real window, warm caches):** without the bake the Dwarven
    Halls 3.0 s, the land 273 rooms in 24.4 s (89 ms a room); with it the Halls 3.4 s, the land 246 rooms in 15.1 s
    (61 ms a room): about 30 % off the land's build, as measured headless. A first bake run right after a cold start
    (14:33) built the Halls in 41.5 s with waits of 0.6-1.9 s: the cache's background pipelines, not the bake (the
    warm run after it had none of that). One frame of 3.4 s blocked (before.other) after the Halls in the warm bake
    run, not explained; the plain run had none (one run each).
    **Bands missing (the user's screenshot, Bruinen Moor 7050, 2026-10-09):** the bake at 9806bda5 held EMPTY bands for
    every room (the recorder read a band's original context, the body had run in a copy), so baked rooms drew no
    bushes, hedges or rock along their sides, and the 30 % above is partly bands not drawn: void until measured
    again. Fixed on branch `bake-bands` (3d9d2f6c; also the meshes inside material tokens named); the whole map is
    being baked again into the same folder; then the check, a new release and the user's runs again.
    **Measured again with the bands (2026-10-09 15:20, branch bake-bands, the whole map re-baked: 22,221 files,
    388,072 band pieces, 172 MB, 28 min; 70 plans checked, none differs):** an Old Forest room's whole build,
    medians over three runs each, alternating, load 4-5.5: without the bake 32 / 58 / 53 ms (means 52 / 58 / 61), with
    it 35 / 31 / 31 (means 52 / 51 / 51). Within the noise: at most some 10 %. The bands' bodies are not where a room's
    time goes; laying them (their batches, the nodes) and the rest of the room are. The plans bake is not worth
    landing as it is; a gain needs the built nodes baked (the scene probe's 9x at ~300 KB a room).
    Left: (a) done above, but void (bands); `play.sh -- --bake=/home/db/mume/storage/bake/adra-2026-10-09` and
    without, in the Old Forest and outside Bree, their long frames compared *screen*; (b) reach_preload_smoke's timing
    check failed twice at 9806bda5 (52 % against 55, load 5.4, another session's tests running), not rechecked on a
    quiet machine; with no `--bake` the code path is unchanged but a local. (c) The bake keyed by the overlay and the
    code, shipped in the release; Discovery mode.
    Open questions: go on with the bake (the walls' setup, the tail and the ground's growth as data: a larger gain, a
    larger change), or stop at the plans and turn to the rest of the perf study (P.1 L3+, the floor shader, LODs)?

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
