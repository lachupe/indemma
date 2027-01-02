---
status: current
checked: 2027-01-02
---
# Performance track plan (2026-12-19)

Plan for Goal 4 (Performance track), building on [loading-track.md](loading-track.md),
[room-build-track.md](room-build-track.md), and [shader-track.md](shader-track.md).

The newest handover, with what is open: [2 January 2027](performance-handover-0102.md), plus the static [Runtime CPU review and Fable handover (2 January 2027)](runtime-cpu-track.md) (`FIX.2560`, `PERF.324`, `PERF.325`, `PERF.326`, `PERF.327`, `PERF.328`, `PERF.329`, and audit updates to `PERF.92` and `PERF.244`).

## Resumed, 30 Dec 2026: the order of work

The user, 2026-12-30: "Study performance tickets, categorize, pick the most important and work on them one by one".
This order replaces every earlier list of next steps. It ranks by what the laptop's online play of 27 and 29 December
lost (19,540 frames and 59 long-frame lines). The sorted list of all 105 open tickets is in workspace
`storage/topics/perf-triage-1230/TRIAGE.md`.

| # | Ticket | What the player feels | Laptop |
|---|---|---|---|
| - | PERF.307, online play waits behind the world (held by the session Optimize) | slow answers | 88 ms median, 249 ms p95 |
| 1 | PERF.205, walls under the body built whole when a find changes a few | a freeze in towns | 0.6 to 2.9 s a frame |
| 2 | PERF.215, everything drawn again when a profile is taken | a freeze at login | 0.8 to 2.6 s a frame |
| 3 | PERF.205, people arriving in the room | a hitch | 16 to 102 ms |
| 4 | PERF.300, PERF.245, PERF.309: single rooms built whole, sound beds, scenery that waits | hitches | one log each |
| 5 | PERF.159, the first start after an update | a long start | 388 to 215 s in one pair |
| 6 | PERF.206, PERF.50: work done in every standing frame | a low frame rate | 16 to 23 ms a frame |

### Handed over on 30 and 31 Dec 2026

Runtime code only, no bake. The tickets stay open. On main since 92e33e9391: all rows but those marked "waits".

| Branch | Ticket | Measured without a picture, on the rented machine |
|---|---|---|
| `perf/205-under-body-1230` | PERF.205 | a find in Bree: 484 to 20 ms in the worst step |
| `perf/215-discovery-refresh-1230` | PERF.215 | see the ticket |
| `perf/205-people-list-1230` | PERF.205 | see the ticket |
| `perf/205-wall-frames-1230` | PERF.205 | first arrival in Bree, map known: 287 to 248 ms |
| `perf/206-standing-leaves-1230` | PERF.206 | doors and windows while standing: 0.4 to 1.7 ms a frame to 0.03 to 0.10 |
| `perf/206-ground-index-1230` | PERF.206 | the minute after arriving in a forest: 1.2 to 3.6 ms a frame less script time |
| `perf/205-surround-ask-1230` | PERF.205 | what surrounds an arrival, asked of the land file's header: Bree 13.7 to 0 ms, Grey Havens 23 to 0 |
| `perf/batch-readback-1230` | PERF.314 | hidden reads of basic shapes on one walk: 6,269 to 0 |
| `perf/205-figure-ahead-1230` | PERF.205 | the figure in the equipment window: longest stall 82 to 267 ms to 7 to 11 |
| `feat/run-report-telemetry-1230` | FEAT.921 | the performance report also sends the frame records |
| `perf/315-surround-ways-1231` | PERF.315 | another way out in sight: the old surroundings stand meanwhile; main thread in Bree 28 to 0.3 ms, worker 1.26 to 0.29 s |
| `perf/270-wall-facts-1231` (on main since 31 December) | PERF.270 | the start's step "Room floors": about 80 to 60 s headless; wall facts take four threads |
| `perf/270-first-view-1231` (on main since 31 December) | PERF.270 | the first view's long frame: 3.5 to about 1 s headless; it no longer goes through the whole map |
| `fix/2141-urgent-wake-1231` (on main since 31 December) | FIX.2141 | an urgent job posted while a background group starts: stuck until the group ended in 120 of 156 rounds of a race test, now 0 of 312 |
| `perf/318-known-cells-1231` (on main since 31 December) | PERF.318 | Discovery: the cave picture is made from the known cells only |
| `perf/317-renew-beside-1231` (on main since 31 December) | PERF.317 | Discovery: rooms changed by a find are built in pieces beside the standing ones, not whole within the step |
| `perf/319-land-parts-1231` (on main since 31 December) | PERF.316, PERF.319 | Discovery: the surroundings stand while new ones are made (nothing standing after 100 of 106 changes, now 50; longest gap 17.4 to 3.8 s); a frame's land in Moria 1.5 to 0.8 s |
| `perf/102-props-steps-1231` (on main since 31 December) | PERF.102 | a room's furniture is laid in steps between frames: pieces over 15 ms 348 to about 110, over 60 ms 18 to about 10 (headless); same furniture in 1,115 rooms |
| `perf/321-furniture-seats-1231` (on main since 31 December) | PERF.321 | the last long furniture steps: torches 91 to 151 ms, now under 8; twenty pillars 95 ms, now under 5 (headless, warm); same furniture in 1,116 rooms |
| `perf/320-quit-window-1231` (on main since 31 December) | PERF.320 | the window closes at once at quit (0.04 to 0.08 s in the real game on Xvfb), the saving finishes behind it; a new start waits for it |
| `perf/300-houses-ahead-0101` (on main since 1 January) | PERF.300 | rooms and spaces built ahead, pieces over 15 ms over 49 places: ways 162 to 27, first step 87 to 10, ground 85 to 48; room 776 408 to 0.3 ms; town houses 18-52 to 4-15 ms, Legend houses 32-198 to 3-18 ms (headless; about 15 % of the first three is the machine) |
| `perf/245-sound-steps-0101` (on main since 2 January, with `perf/323-hidden-list-0101`, PERF.323) | PERF.245, PERF.300 | going back to a loop already played: an area's music 38 to 72 ms to under 0.1, a room's bed 1.9 to 0.2; slow ground rooms (18854, 2746, 9548, 102574) 15 to 27 ms to 3 to 8, once 16; a village's quiet house 20 to 33 to 1 to 4 (headless) |

Next: the rest of PERF.300 (ground read point by point: 18854, 2746; outside houses; houses renewed by a find), what is left of the building ahead (PERF.206), PERF.245. Later: a frame's land made in blocks, so that a find makes only what it touches (PERF.319).
Owed by all in the table: a play check on the laptop.

## The pause of 28 Dec 2026: what stood then

Snapshot of main at `57462a6cf2`, before the resumption above.

### Keep the current room cache

Do not land [PERF.287](../tasks/backlog/perf/PERF.287.md), the experiment retaining
every decoded room. On Arch at `6bd69ee953` with the Laptop preset, Bree and
30,057 rows, **four walking legs had zero repeat room decodes**. Room and layout
misses were 0–1 per leg and lock waits under 3 ms per leg. Newly encountered
edge rooms can still need decoding.

| Startup measure | Normal cache (4,096) | Retain all (32,768) |
| --- | ---: | ---: |
| Repeat decodes | 73,231 of 103,288 | 3 |
| Summed worker decoding | 6.3 s | 2.1 s |
| Summed lock wait | 11.2 s | 1.9 s |
| Elapsed load excluding shaders | 20.9 s | 21.3 s |
| Peak memory | 10,072 MB | 10,955 MB |

Only 732 baseline decodes overlapped another decode of the same room. Main-thread
decoding took 0.25 s. Worker totals overlap and instrumentation can increase
contention. One pair with unequal machine load (12 vs 26) establishes no elapsed
benefit for the extra 883 MB. Revisit only with evidence of a player-visible stall
or a repeatable elapsed gain at acceptable memory cost.

[PERF.286](../tasks/backlog/perf/PERF.286.md), asynchronous profile parsing, also
stays parked. A real 456-room offline profile took 1.8 ms once and 3–10 µs on
revisits. The 502 ms case used 30,000 synthetic rooms. Wait for a real large
profile before risking partially loaded progress. Neither experiment required a rollback.

### What reached main

- **Room data.** PERF.282 replaced the sync JSON round trip with packed data.
  Native load and indexing fell from 322–324 to 60–70 ms, peak process memory
  from 210 to 66 MB and file size from 18.5 to 12.8 MB. Warm first sync fell
  from 551–654 to 125–145 ms, first write from 3.0–3.4 to 2.3 s. Live walking
  verification remains open. PERF.283 packed map load fell from 189.6 to 115 ms
  median over 16 alternating runs with identical digests, unchanged 141 MB memory
  and 33 MB read. PERF.285 secret reveal fell from 18.7 to 0.008 ms median.
  PERF.284 keyed static features remains open without a measured win.
- **Minimap.** PERF.235 native default and script fallback remain on main. Only
  the duplicate handoff was withdrawn. CPU preparation fell from 9.67 to 7.41 s
  with discovery off, 14.33 to 9.08 s for half visited with all shown and 7.08
  to 4.53 s filtered. Quiet end-to-end starts were 14.7 s / 9,704 MB before and
  15.3–15.6 s / 10,084–10,096 MB after. No proven time-to-play gain. The nb5
  freeze interrupted repeats.
- **Alpha.** Baked manifests (`6bd69ee953`), extended session preload
  (PERF.293/238/280), console links (PERF.296), prop placement (PERF.103) and
  loading linger (PERF.270) are on main by `deb2541994`. Across 276 builds of
  275 distinct rooms all 1,148 poses and 1,427 sampled RNG states matched.
  Timing attribution remains open.

### Laptop evidence

PERF.228 reduced the longest first-view stall from 15.6–16.7 to 5.2–5.8 s and
the late stall from 19.2–23.8 to 0.5–2.0 s. Warm settled time from `ed06893ce5`
to `6bd69ee953` fell from 221–234 to 205–212 s, while `fill.room_tiles` rose
from 1.51–1.88 to 2.03–2.70 s **before** the preload extension. Manifest use
was confirmed (2,338 events, 5,551/16,411 hits). Two starts on `deb2541994`
gave 2.17 and 2.63 s with competing desktop GPU use. No FPS or extension timing
claim. The user already arranged two post-bake starts. Avoid duplicate requests.

PERF.270 first-fill disk wait was 0.18 of 5.2 s warm versus 5.3 of 13.7 or
8.5 of 15.1 s cold. PERF.271 Low characters saved 601 MB in textures without
a process memory gain. Keep the user's Medium characters. PERF.229 cold shader
time fell from 388.2 to 214.9 s and loading from 432.6 to 257.3 s in one pair
with 12.3 vs 18.9 GB free. Main limits the change to hidden Intel Mobile
background work. PERF.288 shader compilation showed no gain (0.59 vs 0.60 s).

### Submitted separately, outside main at this snapshot

The alpha gate passed 12 Python and 15/18 Godot checks. Three failures also
occurred on the base. Keep the submitted fixes in the coordinator's queue.

- FIX.2155 hand frontage evidence (`d1782f7ee9`) changes tests only, 172 + 294 passes.
- FIX.2156 cave mask and painting verification plus FIX.2008 duplicate mural
  (`c2ec65a2b8`) passed the gate and 448-room scan. Three unrelated pre-existing
  rooms account for the skipped classification. Both submissions await post-nb5 landing.
- FIX.2157 tree packing (`541641d398`) passed 580 codec checks and is in both
  nb5 landing and bake branches. Fresh-tile `feature_dressing_smoke` remains pending.

PERF.299 on-demand shader replay matched 448 cases and reduced drawn frames
(Mobile 221/221 to 34/211, Forward+ 201/201 to 52/202). Elapsed benefit unknown.
FEAT.660 visuals and PERF.230 pacing await separate laptop results.

Evidence under workspace `storage/topics/` is in
`room-data-1227/{235,282,283,285,286,287}.md`, `laptop-1228/RESULTS.md`,
`crowd-native-1227/prod/{alpha-manifest-1228,alpha-runtime-1228}.md` and
`alpha-checks-1228/progress.md`. GPU and release updates are on the board.

## Hardware requirements optimization

Handover, 28 Dec 2026. Resume on the **Old GPUs** board topic under Performance.
Aim for less than 3 GiB of graphics memory on 4 GB cards and smooth steps on
16 GB shared-memory laptops. Keep visible characters at Medium (2048). Geometry
sharing is deferred. Check the packaged build before making release claims.

- On main at `229ea933e6`, PERF.277 drops Mobile shadow meshes with shadows off,
  PERF.278 streams textures and PERF.292 adds adaptive RAM and VRAM budgets,
  launcher Auto and cache controls. Auto starts at Full and applies hardware
  constraints. Check manual settings separately. See ADRs 0573 and 0575.
- On main at `45819ec600`, PERF.302 skips unused mip reads and limits optional
  startup preparation on shared memory. FIX.2168 touches image pages on workers
  before replacement under memory pressure. The gate passed 14/14.
- Earlier Minimum peak fell from 4,320 to 2,054 MiB. On a dedicated RTX 5070 Ti
  simulating memory constraints at 1280×800 Mobile, Minimum, Laptop and Full
  reported 1,791 / 1,807 / 2,392 MiB in Godot and process RSS of
  12,173 / 12,297 / 14,353 MiB. Do not add these to estimate shared RAM use.
  The player reached 2048 in two frames. Four of five steps were still settling
  at the next input. Worst frames were 58–65 ms. The Full hang after shader
  batch 152 did not recur. This run predates the final worker fixes and had no swap.
  Evidence in `storage/rented/results/perf-shared-start-1228-1228-124949-3696379`.

**Next verification** (PERF.302 and FIX.2168). Recheck the packaged build on
Windows with the 4 GB RTX 3050 Ti that crashed near 4.3 GB and a real 16 GB Intel
integrated laptop. Compare cold Auto, Laptop and Minimum on the same route.
Log driver usage and budget, available RAM, RSS, swap, worst replacement time
(target ≤20 ms under active paging), visible character detail and time to settle
between steps. Recheck Full startup and capture the shader batch if it hangs.
Validate the Radeon Pro 5300M Mac reference separately (ADR 0465). Keep 3 GiB
as an engineering goal until physical measurements support a public claim.

## First-room waits and global preload, 27 Dec

The user requested parallel investigation of shutdown, scenery and fill.ladder
plus a shared resource manifest study. No tests or bakes on Arch for now.
Keep the same room, visible placements, discovery and resource choices.
These findings come from source and earlier logs. No new timing run.

1. **Worker shutdown.** CaveWebSeats.launch can race with the worker clearing
   its desk before registration. A final unused group can also miss a wait.
   Retain a local reference for registration and drain outstanding web jobs on
   catalogue replacement and teardown, including standalone view owners.
   Attribute group submissions and waits by ID before blaming the allocator
   warning on this path. The ObjectDB warning needs its own evidence.
2. **Prop catalogue.** [PERF.238](../tasks/backlog/perf/PERF.238.md) already
   has per-room demand on perf/prep-1227. To avoid a full ID walk, merge
   ordered summaries at export using map order. Keep counts and first use,
   individual bridge events, and live events for portals or unknown rows.
   Make model, substitution, sign and kit choices in the existing game code.
3. **Dressing catalogue.** [PERF.280](../tasks/backlog/perf/PERF.280.md)
   already shares appearances per tile and resources per key and kind. Try
   sharing entire sequences of look references for each kit and plan. Keep
   exact colours, live overrides, priority and the order used by DressingJob.
   Compare both sections independently against the per-room trial. The old
   callback times include resource creation and do not predict savings.
4. **Scenery.** The bridge smoke jumps between rooms. Its headless default
   builds surround meshes synchronously. A windowed game queues them.
   Measure gathering, mesh construction and upload separately on a drawn
   walk. Prop placement spent 1,777 ms in one frame. Attribute room and
   kind first. Floating items can search 841 candidate footprints each.
5. **First room.** In bridge-nb3.log frame 715 the main thread blocked for
   4,619 of 4,800 ms. The fill.ladder label spans room construction. A first
   PeopleFloor.of miss may synchronously wait for pooled decompression of
   people_floors.var. Current main changed background scheduling. Check
   cache misses, worker queue and wait times before moving a read earlier.

Arch evidence and proposed comparisons are under
`storage/topics/crowd-native-1227/prod/` in `shutdown-trace.md`,
`resource-manifest.md`, `scenery-trace.md` and `ladder-trace.md`.
Bake knows of no existing aggregate in 8t, 8tp or 8te. Laptop Performance
has the two existing libraries and hashes for its separate native comparison.

## Room access and startup, 27 Dec

On Arch at e741f3eda2, the installed map has 30,057 rows, 29,099 distinct
server numbers, 958 rooms without one and 94,968 baked side links.
RoomTable indexes IDs and seed cells. MapLayout indexes placed cells. The
ordinary movement path uses those indexes. BakedRooms keeps 4,096 decoded
records. A full pass through all rooms can evict useful entries.

- [PERF.282, position sync](../tasks/backlog/perf/PERF.282.md) tracks the
  second map representation. A cold write visits every room. A warm load
  still parses the whole JSON file in mumecore. Record candidate parity
  before changing this handoff. The laptop session owns network timing.
- [PERF.238, prop preload](../tasks/backlog/perf/PERF.238.md) and
  [PERF.280, dressing appearance](../tasks/backlog/perf/PERF.280.md) share
  perf/prep-1227. The proposed fast path checks the loaded rooms.var digest
  against room_tiles.bin. The prop pass still walks compact IDs once.
  Compare total loading and retained memory before attributing any gain.
- [PERF.169, memory](../tasks/backlog/perf/PERF.169.md) includes the feature
  catalogue. A keyed export of its 12,726 keys would occupy roughly 4.37 MiB
  with compressed rows or 10.31 MiB with plain rows before container costs.
  Measure misses before choosing. Secret discovery separately rebuilds
  approaches over all sockets and secret sides. Count the affected rooms
  before changing that logic.

Arch evidence lives under storage/topics/crowd-native-1227/prod in
room-access.md, room_census.txt, indirect.md and featureindex.md.

## Adaptive terrain bake and rock faces, 27 Dec

The user approved implementing the Adaptive terrain bake after the earlier
runtime trial. [PERF.142, Adaptive terrain](../tasks/backlog/perf/PERF.142.md)
now has an integrated local branch, `perf/terrain-study-1227`. The two Python
steps 8r and 8re read the existing land store and export `ring0.bin`.
Same cut pixels, dimensions and clipped origin select the same ready geometry.
The index also records known plain tiles. A changed snapshot takes the live
worker path. The game reads only the needed payloads. Validate against native
and script meshes for all four alignments and confirm visible-frame timings
before shipping. The older 55 MB figure was a prototype with different packing.
The production comparison is in `prod/baked_visible.md` on Arch under
`storage/topics/crowd-native-1227/`. The release freeze still blocks testing.

[PERF.275, rock faces](../tasks/backlog/perf/PERF.275.md) followed the user's
approval on 27 December. Local branch `perf/rock-1227` at `5fe88a5b1d` extends the
existing 8t ground record. New tiles with saved faces skip the all-room face task.
The game checks actual side inputs, seams and terrain samples at attachment.
Changes, split rooms and misses use the game generator. Old packs retain
the original preparation. Keep openings, discoveries and materials live.
The separate [BAKE.207 wall facts](../tasks/backlog/bake/BAKE.207.md) remains held.

Bake was asked about 8t integration on the board. No release or store change.
See `prod/reviewrock.md` for the static review of the earlier tip. Its findings
were addressed in code. The freeze blocks compilation and proof. After clearance,
compare kept and cold results, incremental bake time, archive and memory cost,
nonempty hits, settlement and the first walk. The 17–19 second draw stall is
still unattributed. Use the same world and settings on both sides.

**Other startup candidates** are ranked in `prod/startup_rank.md`. Start with
ordered prop requirements by room and dressing appearance descriptors. The
26 December laptop run spent 17.872 and 14.158 seconds in the respective
callbacks including runtime work. Split lookup from resource creation before
estimating savings. Next consider way candidate indexes and indexed feature
records. Keep the 97.1 MiB feature attribution separate from timing.

## Five comparisons, 27 Dec

The user approved all five, including the C++ worker versus fully baked Adaptive
geometry. Run on Arch after the release freeze lifts. Preserve Medium characters
with Low model textures. The laptop session owns background scheduling (PERF.228)
and will check the late stall on its next available start. No extra laptop load.

**Where the 145.281 s went.** In 18 complete intervals on Dec 26 the game spent
at least 85.83 s before drawing. Subtracting all 55.451 s of timed work still leaves
at least 30.38 s of other work or waits before drawing. Separately, 24 slow draws
while the window lacked focus took 19.3 ±0.3 s. Up to 96 s remain unclassified.
The wall facts span overlaps these figures. Worker CPU and possible savings cannot
be inferred from that span.

**Closer reading of the 96 s remainder.** Combining 43 logged long frames with
19 history intervals leaves about 71 s unclassified if frame sampling was continuous
and timestamps align. At least about 52 s of the original gap were before drawing
outside the seven callbacks, and about 22 s in drawing and after. The intervals cover
1,048 frames, 857 at least 100 ms. The worst recorded frame across the entire room
stage was 4.904 s. There is no 17 s frame here. See residual.md for the assumptions
and sensitivity to missing data. These figures replace the earlier bounds under
those assumptions. Do not sum the two estimates.

Four Dec 27 warm tours also had a late 17.25–18.83 s draw stall hundreds of frames
after the first. The separate scheduling trial improved the worst early draw wait
from 9.612 s to 0.006 s, but stopped before the late stall. Compare through settlement.
In all four late frames, room fill took 1.325–4.804 s and static memory rose by
69–72 MB. The main thread was blocked for 97.9–99.9% of draw and after. The
single launch of rock faces for all rooms after floors, shells and model loading
fits the evidence. No historical timestamp proves it. See late-stall.md.
The laptop team owns the priority-only run through settlement. On Arch measure
with faces enabled and disabled on the same scheduling policy, recording dispatch,
first work, final result and collection against the stalled frame. If supported,
test smaller submissions while retaining background priority and identical faces.

**Adaptive geometry.** On the existing forest sample, 41–51 visible tiles need
refinement. The worker polls before submitting at most two batches of eight each
frame. Even instantaneous computation needs at least three to four frame intervals
before all visible results can be collected from a cold tile cache. This is a reason
to favour the prebaked trial. Check the first and full frames separately and include
decode, index, GPU submission and file size. The earlier 5.6 ms baked and 1.0 ms
worker figures are main-thread costs on a dummy renderer.

| Trial | What decides it |
| --- | --- |
| [PERF.270 room preparation](../tasks/backlog/perf/PERF.270.md) | Reconcile step time plus gaps after the first join. Separate unfinished batches from finished results awaiting collection. Match the late stall to face dispatch. Draw overlap is a subset. |
| [PERF.239 bounded reads](../tasks/backlog/perf/PERF.239.md) | Compare one group against 128 tiles per group on the same build. Check first floor, peak staged rows, peak memory, settlement and parity. |
| [PERF.169 feature packing](../tasks/backlog/perf/PERF.169.md) | Compare retained and peak memory, lookup cost and all feature rows. Preserve editable overlay and restore behaviour. |
| [PERF.271 texture ownership](../tasks/backlog/perf/PERF.271.md) | Count each texture handle once. Report unknown allocations separately. Do not add renderer bytes to process memory. |
| [PERF.142 Adaptive geometry](../tasks/backlog/perf/PERF.142.md) | Compare first and fully refined rendered frames, verify pixels and ordered geometry at four alignments, and count archive plus index bytes. |

Arch evidence and run recipes in `storage/topics/crowd-native-1227/prod/` include
gaps.md, residual.md, late-stall.md, waves.md, pack169.md, tex271.md and visible.md. All five are experiments
pending measurements. No change of defaults or release bake is implied.

## Memory, disk and room preparation, 27 Dec

The user asked what consumes memory and what takes 216 seconds. The laptop session
confirmed that memory and disk are ours. It keeps first-frame scheduling. Compare the same
build and graphics settings on a quieter machine before inferring a normal startup time.
The 26 Dec 12:18 and 27 Dec cold runs differ in character textures, atlas and terrain.

**The 216.141 s settling stage.** The 26 Dec Mobile run spent 14.723 s through read
completion, 55.451 s inside measured main-thread callbacks, 145.281 s between or outside
those callbacks after reads and 0.686 s outside the internal timer. Props and dressing
accounted for 32.030 s of the callbacks. Creating floor meshes took 1.628 s. The wall facts
interval spanned 104.980 s including callbacks and waits. Do not add it again. The later
wall overlap change makes this historical sequence unsuitable for predicting the new build.
The last 158.598 s had no other pending startup row, though rendering and other work continued.

**Disk and memory.** The 27 Dec cold run had 6,102 MiB of game swap before room filling.
At least about 24.871 s of sampled page waits overlapped its first room fill. Use PERF.270
to isolate main-thread work and separate storage reads from paging. On the local pack the
room and shell workers request 78.29 MiB compressed. Shared terrain, overlay and layout
ownership is tracked in PERF.169. [PERF.271](../tasks/backlog/perf/PERF.271.md) tracks
texture ownership. Local matched character images differ by 534 MiB of compressed texture
payload between Medium and Low. The laptop's graphics memory shares physical RAM and its
renderer counters must not be added to process RSS.

**Adaptive terrain.** The bake stores cuts and height data. Runtime chooses the triangles
around cuts and joins fine and coarse patches. The earlier PERF.142 experiment reproduced
all 6,068 tile cases with baked topology at about 55 MB compressed. The sparse worker trial
had lower main-thread cost and no new pack. Neither cited laptop run enabled Adaptive.
Retain the worker approach pending measured time to visible terrain.

Evidence on Arch under `storage/topics/crowd-native-1227/prod/` includes floor-breakdown.md,
memory-review.md, disk-review.md, room-bytes.txt and texture-census.txt.

## Online room entry review, 2026-12-27

The user asked “So what else is eating those 158 ms per step?” and “Send found problems to other agents, fix some most critical parts yourself.”
This takes priority over further cave work. The separate laptop team keeps PERF.249 (room items, minimap and HUD corners), PERF.222 (tile order) and PERF.232 (neighbours). Online game performance keeps FIX.1942 (crowd layout).
The laptop probe at 1fc9736c61 recorded 33 online step frames in the Blue Mountains halls on Dec 26,
23:09–23:10 UTC, before the room item and drawing changes. Other logged online frames in the same window
had a median of 32.77 ms. The two example columns below each describe one whole frame.
Each uses exclusive timers plus remaining phase time. Rounding accounts for differences under 0.02 ms.
GPU time overlaps the CPU figures. The buckets measure work done, not potential savings.

| Time in ms | Median frame 17033 | Mean of 33 | Slowest frame 16434 |
|---|---:|---:|---:|
| Corners, minimap, contents | 30.39 | 44.21 | 32.14 |
| Session and packet work | 26.70 | 26.96 | 47.24 |
| Other world and callbacks | 21.07 | 18.75 | 28.32 |
| Crowd and room characters | 5.81 | 16.76 | 165.98 |
| Draw phase | 17.47 | 12.54 | 16.27 |
| Unassigned phase time | 11.47 | 12.54 | 37.69 |
| Other UI and features | 17.57 | 12.02 | 26.12 |
| Other step work | 15.29 | 10.07 | 22.48 |
| Roster and target bar | 4.73 | 9.42 | 60.78 |
| Audio | 3.91 | 5.86 | 28.90 |
| Streaming | 3.35 | 2.66 | 4.00 |
| Total | 157.75 | 171.78 | 469.93 |

The worst frame spent 102.04 ms in crowd, 15.02 in step.people.crowd, 48.92 reading Room.Chars and
53.76 building the roster. The room contents reader took just 0.38 ms there, though 13 other steps
spent over 1 ms in that reader. No step recorded a model miss or room tile fill. First-step streaming
reached 26.53 ms. The figures do not rule out page faults.

All three first-pass fixes are on main as of 27155dae67. PERF.250 indexes the aim key when bindings change.
PERF.251 counts exact person targets once per roster, retaining no cache between packets.
PERF.252 avoids rereading the 996 KB shipped database for a creature without a model, avoids JSON
round trips on sightings and checks descriptions without building a complete creature entry.

| Arch check | Before | After |
|---|---:|---:|
| PERF.250, 60 flee hint lookups | 13.917 ms | 0.024 ms |
| PERF.251, mean list preparation for 1 person over 16 runs | 19.5 µs | 20.2 µs |
| Same test with 8 people | 562.5 µs | 103.7 µs |
| Same test with 24 people | 2999.4 µs | 192.2 µs |
| PERF.252, 200 unchanged sighting comparisons | 10.260 ms | 0.030 ms |

The sighting test also counted zero additional database reads for model removal and changed sightings.
These isolated checks do not predict whole-frame savings. Online game performance owns PERF.253,
which batches changes after sightings. That session reported 20 database queries down to 4 for five
sightings. It also owns the search for space on genuinely crowded floors after FIX.1942 fixed stale floors.
The four positional refresh requests below are a separate issue.

Compare the same route with the cheaper session probe. Session time includes probe overhead,
so a lower number there cannot be credited to game changes alone.

### Second runtime pass, 2026-12-27

The user asked to continue all five leads and “Keep the C++ option in mind.”
Compare measured work on Arch with the same room and controller inputs. Whole-frame results still need a later laptop walk.

- PERF.255 batches position-triggered roster rebuilds until the outermost call returns. Keep sighting updates under PERF.253 separate.
- PERF.258 partitions the wishlist by compiled trigger. PERF.259 resolves open views once during Room.Info.
  The original LiveCapture and DoorState scopes were 2.13 and 4.10 ms median, including unrelated work.
- PERF.256 checks pinned, deliverable sound resources before availability probes. Thirteen of 33 step frames
  spent over 1 ms in both audio players, none reached 4 ms in both. The timers include voice setup.
  Bed selection can skip traversal entirely. Before coordinating the independent ticks, measure how often
  both traverse the same graph with identical door and discovery state. PERF.245 covers marked emitters.
- PERF.257 avoids redundant container refreshes and defers footprints until automatic placement.
  Merge with FIX.1967 using its stable placement order and fixed ahead direction.
- PERF.260 prepares the room inverse transform and door list per crowd pass. Online game performance
  owns the size search for a floor where no strict level fits. Check the first and repeated searches separately.

All six changes passed independent review and branch checks on Arch. At main 27155dae67 the two
packet changes had landed. The coordinator has the remaining four branches.

| Arch check | Before | After |
|---|---:|---:|
| PERF.255 roster rebuilds on move / reconfirmation / peek | 4 / 1 / 3 | 1 / 1 / 1 |
| PERF.256 availability probes for 32 sound selections and reads | 64 | 0 while pinned, 64 after close |
| PERF.257 container refreshes over 120 frames each, unlisted / unmatched / lost view | 120 / 120 / 120 | 0 / 0 / 1 |
| PERF.258 automatic capture candidates per packet with shipped rules | 105 | 0 |
| PERF.259 door lookups on arrival with three open directions | 6 | 3 |
| PERF.260 time for 1,452 floor checks, single point vs prepared inputs | 6.535 ms | 4.857 ms |

The old container and door counts follow from the previous loops. Audio counts are calls, not measured disk reads.
The roster comparison used the same fixture with batching disabled and enabled. Both logged the same five
missing-data errors on a synthetic map. The floor timing excludes measured stage bounds, sorting and retries.
Repeat the laptop route after integration before assigning any reduction in the 157.75 ms median to these changes.

Arch evidence and reproduction scripts are under storage/topics/runtime-review-1227
(analyze.py, budget.py, frame.md, map.md, stream.md). Keep the original trace private.

### Crowd placement and native code, 2026-12-27

All six changes above are on main at 049c22b380. The next request was to measure remaining placement
costs, try C++ and identify other native work. The separate webcockpit follow-up was dropped.
The online performance session has the no-fit search evidence (board e73c2a37e985). Search rules stayed unchanged.

Headless Arch, Godot 4.7.2, instrumented 049c22b380, Linux x86-64 GDExtension trial only.
Medians in ms for a fresh set_viewer call, including data transfer and placement. Ten timed cycles per case,
rotating order after warmup. Identical final candidate order, positions, overflow, levels and attempt counts.
The second trial also checked exact combat grid order. The fixtures are synthetic. Repeat relayout on all
ordinary cases reused the floor and took 0.21–1.18 ms on the baseline.

| Fresh room | Current | C++ sort only | Early GDScript filter | Early C++ filter | C++ filter and sort |
|---|---:|---:|---:|---:|---:|
| Open, 8 | 1.36 | 1.33 | 1.36 | 1.29 | 1.28 |
| Furnished, 24 | 10.83 | 10.67 | 10.01 | 8.64 | 8.52 |
| Measured ledge, 24 | 13.39 | 13.17 | 12.58 | 10.75 | 10.48 |
| Fully obstructed stress case, 8 | 270.11 | 270.19 | 87.10 | 19.99 | 19.99 |

The furnished room tried six passes over 1,577 candidates. Its baseline scan took 7.48 ms and sorting
0.14 ms. The ledge tried seven passes over 2,069 candidates, with 9.60 ms scanning and 0.22 ms sorting.
Holding sorting constant, the C++ filter beat the same early GDScript filter on all ten pairs for both
rooms. Paired median savings were 1.37 and 1.74 ms. These include packing. Rejecting points early also
saves visibility work, so only part of the baseline gain is attributable to native code.

One oversized obstacle forced 71,621 candidates in ten attempts. Even a repeat tried 71,321 candidates
in nine attempts (266.80 ms baseline). The native fresh run still spent 17.17 ms generating positions.
This artificial limit case cannot explain a logged walking frame without matching retry counts.

| Twelve fighters | Current | Prepared grid loop | Native grid filter | Native grid and lattice filters |
|---|---:|---:|---:|---:|
| Measured floor | 7.62 | 6.81 | 6.56 | 6.52 |
| Same with props | 7.09 | 6.21 | 5.29 | 5.06 |

The legal grid alone took 4.66 and 4.45 ms inside fight placement. Reusing the door list and inverse
transform in a direct loop saved about 0.8 ms before native filtering. Keep placement policy, measured
areas, visibility, stairwells, room roles and changing state in the game. Test shared clearance boundaries,
transforms, bridges and fallback without the library before adopting a batch filter. Avoid a second rule
for single points. Retain script sorting unless more data warrants exact tie parity across platforms.

Arch evidence in storage/topics/crowd-native-1227 includes the C++ source, review, trial patches,
probes, logs, paired reports and reproduction instructions. The two controlled runs passed with 550
and 220 observations respectively. No code shipped. No laptop or whole-step gain inferred.

**Next native candidates in order**

1. Batch obstacle and doorway checks for crowds and combat from the same packed inputs, as above.
2. Room and side tile preparation (PERF.239 and PERF.236). NativeBands already unpacks mesh arrays.
   Compare grouping by tile and computing distances once in script against a native pass returning
   ranges and priority keys. The local sample had 29,864 rows, 3,095 room tiles and 6,494 side tiles.
   Keep resource creation and upload in Godot. Measure startup and movement separately.
3. Adaptive terrain (PERF.142). Benchmark worker mesh generation separately from uploads if readiness
   delays visible terrain. The earlier synthetic trial reached 2.43 ms on the main thread with 128.21 ms
   to worker readiness. The logged laptop settings skipped Adaptive.
4. Minimap preparation. Profile packed link filtering, clipping and label candidates separately from
   drawing, cancellation and waits. The old 28 s overlapped other loading and is no estimate of savings.

Prefer precomputed static wall facts and direct neighbours to repeating that work in native code.
Avoid moving live UI, scene ownership, packet routing or hearing policy into a second engine.

### Next native work and threading, 2026-12-27

The user asked to continue the native transition and investigate spreading the work. While
the combined candidate waits on the release bake, compare opt-in C++ Adaptive topology
(PERF.142) with the script worker and reuse minimap link decisions (PERF.235). The player
should get the same terrain and discoveries with less waiting during loading and movement.
Keep both changes separate from the first candidate until measured.

Performance owns background group priority and the pool ratio in PERF.228. Performance
neighbours owns individual task timing in PERF.269. Compare admission, pool delay, ground
lock wait and work duration separately. Ground lock wait is part of work duration.
The shared cap on queued jobs does not cover FanOut groups or every direct task.

Trial branch `perf/269-worker-timing` at `967f753c62` builds on `4284761f1e`.
The user requested native minimap preparation, a shared mutex investigation and another
look at the loading stage remembered as room sides. This advances the native minimap
trial ahead of the old measure-first proposal. Independent static review passed for trials.
The release freeze still blocks the native build and runtime checks.

- **Minimap preparation, PERF.235.** `INDEMMA_NATIVE_MINIMAP=1` merges reverse edges in
  C++ from the current profile's visible directed exits. The script retains room knowledge,
  non-unit links, signs, colour and redraw. The comparison covers both directions of run
  order, full and filtered profiles, co-located neighbours, hidden doors and levels.
- **Adaptive terrain, PERF.142 and PERF.269.** A cut snapshot holds a small neighbourhood
  of terrain discontinuities. `INDEMMA_NATIVE_TERRAIN=1` builds the nearby triangle arrays
  from that snapshot. `INDEMMA_SEPARATE_TERRAIN_LANE=1` permits one such batch to run
  alongside the regular ground worker after warm-up. Keep the shared first-run guard, the
  original mutex for base, mask, mipmap and level work, and uploads on the main thread.
  `INDEMMA_WORKER_TRACE=1` records individual task delays. Trials are independent.
- **First room fill, PERF.270.** The 26 Dec laptop start spent 216.141 s in Room floors,
  the sole remaining stage for 158.598 s. Walls & doors took 0.675 s. SideFill runs separately.
  The 27 Dec cold trace showed at least 24.871 s of disk wait during a 38.272 s initial
  room fill. It cannot separate file reads from paging. With `INDEMMA_FRAME_DETAIL=1`,
  inspect clocked rooms.* samples on long frames. Store access can hit a cache. An absent
  scope is unobserved. The longer tail still needs props and dressing measurements.

Arch evidence and reproduction details live under `storage/topics/crowd-native-1227/`
in `terrain/lock-audit.md`, `prod/sideload.md`, `prod/review-next.md` and `prod/resume.md`.

On twelve threads, normal JobQueue and TileRing admission together allow six concurrent
jobs. Draining held work can bypass that limit. The laptop session's synthetic probe
measured a 1,951 ms draw-like wait behind a 2,001 ms urgent group and zero milliseconds
behind a low-priority group. Verify the effect on actual frames before changing defaults.
See `storage/topics/perf-228-1226/cause.md`.

### Production candidate for crowds and tiles, 2026-12-27

The user asked to prepare crowd clearance for production and implement tile preparation as
a second module. This supersedes the earlier opt-in-only plan. PERF.264 uses native clearance by
default when native bands provide it. `INDEMMA_NATIVE_CROWD=0` keeps tile acceleration while
disabling clearance. PERF.239 uses the same library to order room tiles and pack ground and tree
groups. The script fallback computes priorities once. PERF.236 maps side frame names once and
keeps squared distances until the aim changes, retaining the original sort on every wave.

The laptop session keeps PERF.228 scheduling. All original FanOut.start calls are unchanged.
Coordinator requested one combined branch after the second bake. The extension adds no
indemma-libs dependency or pack format. The existing band_body jobs in release.yml and
tools/release/native.sh cover Linux, Windows and macOS. Local tests used Linux x86-64 only.

**Development measurements.** Arch headless, 4284761f1e on edc78d93db, before the second
bake. These figures measure the specified work. They do not predict Play time or laptop frames.

| Work | Original | Revised |
|---|---:|---:|
| Room priority sort and grouping across 12 starting tiles, median | 31.154 ms | 0.221 ms native, 10.462 ms script |
| Ground geometry batch visits, including index construction | 137,044 | 21,322 |
| Side frame and queue setup | 4.704 ms | 1.534 ms |
| Side wave selection, all waves | 233.061 ms | 106.496 ms |
| 24 people with props, fresh placement | 10.419 ms | 8.311 ms |
| 24 people on a ledge, fresh placement | 13.123 ms | 10.528 ms |
| 12 fighters with props, fresh placement | 6.154 ms | 4.993 ms |

Exact order and rows matched across 3,098 tiles and 29,864 rows, including a missing login tile
and disabled, full and light tree settings. All 11,306 ground rooms matched the full batch scan.
Peak process size in the parity probe was 623 MiB including the comparison data. Packed group
storage was 70,012 or 158,588 bytes. Side measurements are one paired run on 6,508 tiles with
52,064 bytes of temporary keys, 87 ms to the first wave and 4,517 ms for all waves. The linked
crowd comparison had 264 observations with no mismatch. Ordinary repeat layout times barely changed.
The fully blocked case is a stress test. Its retries remain under Online game performance.

Arch evidence, probes and input hashes are under `storage/topics/crowd-native-1227/prod/`.
The initial real-map fallback run rejected a layout and room order mismatch at room 10 before
the new bake. Recheck with the matching package, along with the landing gate and loading time.

### Linked native room library trial, 2026-12-27

The user requested an implementation, link and test of the crowd proof of concept and parallel
investigations of the other three areas. [PERF.264](../tasks/backlog/perf/PERF.264.md) uses local
branch `trial/crowd-native-1227` at 653685a1ba on 049c22b380. Keep the trial opt-in.
The online session owns unsuccessful size searches. Performance confirmed the tile investigations
were free and flagged PERF.228 work in the same queue callers. Coordinate before touching those files.

**Native core.** Keep one room library and separate computation from bindings. The first header,
`native/band_body/src/crowd_clearance.h`, has no Godot dependency. NativeBands accepts packed
points, prop circles, doors and clearance values, and returns survivors in original order.
The same call serves ordinary placement and legal combat grids. No persistent copy of world state.
Room policy, retries, sorting and scene access stay in GDScript. An absent method or unavailable
library leaves the script checks active. Build with `tools/build_native.sh --only=band_body` and
opt in with `INDEMMA_NATIVE_CROWD=1`. Test default and native together on identical inputs.
The standalone address and undefined behavior sanitizer run checked 184,500 candidate points.

**Linked results.** Headless Arch, Godot 4.7.2, ten alternating pairs after warmup, ms per fresh
set_viewer, including packing and live placement. Both paths use the prepared combat grid loop.
The native path rejects obstructed points before visibility, so savings include the change of order.
All six fixtures include three doors.

| Fixture | Script | Native | Faster pairs |
|---|---:|---:|---:|
| Open, 8 | 1.34 | 1.29 | 10/10 |
| Furnished, 24 | 10.58 | 8.53 | 10/10 |
| Ledge, 24 | 13.41 | 10.78 | 10/10 |
| Paired combat, 12 | 6.86 | 6.64 | 9/10 |
| Furnished combat, 12 | 6.55 | 5.33 | 10/10 |
| Fully obstructed stress case, 8 | 262.56 | 19.22 | 10/10 |

The linked probe recorded 264 observations with no discrepancies in ordered candidates, grids,
positions or fallback state. Ordinary repeat relayout medians changed by at most 0.011 ms.
The fully obstructed case repeated the unsuccessful search (262.26 vs 19.07 ms).
The crowd smoke passed 8,171 checks with the filter active and 8,171 with a missing library
override. An older binary was checked by code inspection only. No real-map sweep, laptop walk,
package gate or rollout. The test scripts and verified incremental Git bundle are in
`storage/topics/crowd-native-1227/poc/` on Arch.

**Rust later.** Keep C++ for this proof because the project already builds and distributes this
library. If memory safety or ownership across worker threads becomes a reason to adopt Rust, compare
one pure routine behind the same Godot binding and replay the ordered test corpus. Include build
and packaging cost on each target, peak memory, conversions and end-to-end time. A later port
would replace the templated loop and add an adapter for contiguous buffers. It need not change
GDScript callers. No Rust dependency or speed claim in this trial.

**Tile preparation, PERF.239 and PERF.236.** The current pack has 29,864 rows in 3,098 room tiles
and 6,508 side tiles. The standalone C++ experiment on the actual rows measured 285 to 68 µs
for full grouping and 319,532 to 158,588 bytes of vector storage, excluding allocator metadata.
These are C++ layout comparisons. Godot allocation and startup savings remain unmeasured.
Mapping frame names once can avoid 3,002,246 comparisons. Cache priorities but retain each wave's
sort. That preserved order and reduced selection from 2.30 to 1.02 ms. Skipping later sorts
changed 2,016 delivery positions at the origin. First try cached keys and the frame map in script.
Measure queue time and peak allocations after PERF.228 before porting grouping or changing workers.

**Adaptive terrain, PERF.142.** Neither supplied laptop trace enabled Adaptive. The cut mask
census over 20,808 plate centres and four alignment cases gave median 30 and p95 66 refined
tiles out of 225. The forest sample had 53–63, above the synthetic 43. On a cold Adaptive arrival,
time the wait for the ground worker lock, topology production and first visible upload separately.
Only the topology loop is a candidate for a packed native batch. The pre-landing first-view
freeze trace supplied by Performance cannot serve as a baseline for this change.

**Minimap, PERF.235.** Preparation finished 233 s before world tiles on both laptop starts.
Worker contention and cancellation are unmeasured. Just 7,540 of 180,342 possible sides in
the raw seed could have an irregular link. Try a candidate direction mask before a native port.
Keep profile and discovery checks live, and account for edits. This is separate from the redraw
work in PERF.249. The 95.8% reduction is an upper bound on direction checks for this stage only.

Evidence and reproduction scripts on Arch are in `storage/topics/crowd-native-1227/` under
`poc/`, `tiles/`, `terrain/` and `minimap/`.

## Adaptive terrain and walking, 2026-12-27

The user said “Go on with the runtime approach for sparse terrain. Also check how often the perimeter search is called while walking.”
This replaces the bake proposal for [Adaptive terrain, PERF.142](../tasks/backlog/perf/PERF.142.md)
and brings [nearby room search, PERF.234](../tasks/backlog/perf/PERF.234.md) forward from deferral.
Performance neighbours owns these two. Use an offline walk and separate per-step counts from idle work.
Coordinate with laptop Performance, Live session bugs (PERF.249, inventory, minimap and HUD)
and Online game performance (FIX.1942, crowd layout). Keep online costs separate from offline evidence.

The offline counter on 7f21d64c93 verified 20 moves from Trader’s Way in the Blue Mountains
and 20 from South Mason Road in Bree. There were 44 and 46 searches respectively. On 34 of
the 40 moves only two calls ran. None ran during settling or the 120 stationary frames at
each destination. Defer the perimeter rewrite. The halls route revisited rooms and the
probe used OfflineLink, so it cannot reproduce live room content messages. A worker group
allocator error followed the success marker at exit. See PERF.234 for the exact route log.

Adaptive terrain on perf/142-runtime-1227 at 7eb30d0d62 skips empty cut regions and prepares
the remaining meshes in batches on the ground worker. The 225-tile synthetic cliff fixture
passed 814 checks. On the final tip, main-thread preparation fell from 271.12 to 2.43 ms.
All tiles were ready after 128.21 ms with explicit waits. This leaves real-world upload
and first-visible-frame cost unmeasured. The extra shader parity test had identical failures
on main and the earlier terrain branch. Track that separately in FIX.1439, ground snapping.

## Performance handover for the next session

On 2026-12-26 the user asked to proceed with BAKE.209 in agreement with Bake and investigate the
other slow steps in parallel. **Check package status for the land and cave work below.** Performance owns the cancellation
follow-up on Bake's combined far branch. Leave it to that session. Bake confirmed on the board
(843dd2c98adf) that it has no work in progress on 5, 7k or 7s. Recheck the board and ticket owners
before coding. Read the repo instructions, run `tools/status.py brief --topic="Performance track"`
and check the latest main. Take one bounded change per worktree.

Bake measured step 8f on matching inputs in two separate pairs. BAKE.209 (far inputs) went from
658 to 290 s over 1,092 tiles with different starting loads. BAKE.210 (drawing) went from 285.5 to
251.4 s. The four far files matched in both comparisons. The combined branch plus restart repair
is `perf/209-recovery-1226` at 859e050d67. Independent review passed for both tickets.
The parent keeps drawn files until acceptance, with up to nine drawings on disk. A failure during
active drawing before the harness returns a driver can still abort the run. The two scheduling tests
now count pending worker replies and undrawn inputs separately. All 113 focused tests passed,
including restart during compression. Each timing-sensitive test also passed 20 repeats. Repacking the shared
sampler's 245 ground tiles exactly reproduced the shipped 35,052,555-byte file. See
[BAKE.209](../tasks/backlog/bake/BAKE.209.md) for evidence and check the board for landing status.

### Spatial indexing audit, 2026-12-26

The user expanded the first two trials to all five with “I guess go with that list”.
The laptop Performance session took over the track (board c27b505aef62). The results below
supersede the initial priorities and sizing estimates in the audit.

1. [Static wall facts, BAKE.207](../tasks/backlog/bake/BAKE.207.md). **Laptop trial stopped
   on the user's instruction** (3ab184edbe01). No rerun or production handover is pending.
   The first control timed out at 1,500 s without reaching settled and logged 79 errors
   involving Beorn farm assets. No comparison arm ran. The effect on Play and peak memory
   is unknown. Arch trial a2132dfd83 passed 47 checks. All 29,987 eligible rooms matched
   with secrets hidden and unrestricted. The partial map matched 304 rooms. The 2,324,616-byte
   file took 35.724 s to generate and 0.381 s to write. Preparation took 0.731 s with
   secrets hidden and 3.984 s unrestricted because 3,631 rows needed repairs.
2. [Direct neighbours, PERF.232](../tasks/backlog/perf/PERF.232.md). Independent review and
   gate passed on perf/adjacent-1226 at d399e7769847. Handed to Bake maintenance for the
   package after nb2-1226 (181b92212040). All 120,228 ordered sides matched on the projected
   layout. The median sweep fell from 882 to 136 ms. Ship the reader and new layout.var
   together. Repeat beside_probe on the real package without --layout, run the map smokes
   and measure startup and walking.
3. [Ground columns, PERF.233](../tasks/backlog/perf/PERF.233.md). Defer. The estimated
   0.4–0.6 s loader saving would miss the Play wait in 14 of 16 completed laptop starts.
4. [Sparse terrain, PERF.142](../tasks/backlog/perf/PERF.142.md). The measured laptop
   settings skip Adaptive terrain. Corrected count across four alignments is 6,068 references
   and 5,496 masks. For Adaptive, test worker generation in game before adding a bake.
   Headless forest arrival took 180 ms of main-thread work live, 66 ms with baked masks
   and 1.2 ms with worker generation. Check stale results and GPU uploads in game.
5. [Perimeter search, PERF.234](../tasks/backlog/perf/PERF.234.md). Defer pending a walking
   profile. Ordered results matched for 1,037 sample rooms. Radius 12 saved about 85 µs
   per query per level. Small searches were flat.

The last three trial branches were archived on the edit machine. Each ticket names its bundle.
Arch logs for walls and neighbours are under the spatial/build folder alongside the audit.

### Original spatial audit

The user asked for a parallel investigation of the whole codebase, including what can be baked ahead.
This took priority over the cave revision and tour work below. The list below records the original audit.
Audited client main b067bc51a2, including Python producers, shared map readers, runtime, native
bindings and a search of tools, shaders and services. This was a targeted source and data audit.
The laptop logs are from 7f443584cd. Arch probes use the local world files. No package or
engine run. The detailed findings and reproducible probes live under
`~/mume/storage/topics/performance-laptop-1226/spatial/` on Arch in `bake.md`, `stream.md`
and `game.md`. Timings below cover only the work named.

**Reuse the existing indexes.** RoomTable has seed cells, MapLayout has laid-out cells per frame
and storey and RectIndex applies the exact shape tests. Ground, room and side chunks already have
directories. There are 30,057 seed rooms, 29,864 room rows in 3,095 room tiles and 6,494 side tiles.
The room exporter uses eight 16-unit layout cells per axis (room_tiles/kinds.py). Side chunks
use 64 units and near terrain uses 32. ADR 0428 describes a common 64-unit grid. Current producers
differ. Match by frame name, storey and transformed bounds, never raw tile or frame numbers.

**Original proposals before measurement**

1. [BAKE.207, static wall facts](../tasks/backlog/bake/BAKE.207.md) remains the strongest measured
   loading lead. Bake with the game's ShellFacts and read packed WallColumns.
   Preserve concealed exits, then update changed rooms and affected neighbours for discoveries,
   openings, footprints and edits. The earlier trial read about 0.8 MB compressed in 112 ms.
   Cold and warm wall phases took 88.235 and 89.158 s. Tiles finished 194.207 s after graphics
   cold and 8.874 s before graphics warm. Measure time to Play, memory and swap as well as facts,
   including the effect of [PERF.222, overlapping wall work](../tasks/backlog/perf/PERF.222.md).
   Check all rooms and changing profile states. Keep the existing 2 s wall target.
2. **Ordered side neighbours** are the first new shared lookup to prototype. The layout producer
   already computes all four lists in bake/layout_rooms/layout_emit.py, room_of. Compare these with
   MapLayout._beside_body on the final layout before exporting ranges of room numbers. Four sides
   per seed row would cost 480,916 bytes of int32 offsets plus 4 bytes per reference. Preserve empty,
   multiple and asymmetric results, array order, hills, overlaps, lifts, storeys and frame boundaries.
   Keep the direct seed shortcut and recompute changed geometry including neighbours. Measure
   layout.beside calls, allocations and CPU during walking and startup after removing any overlap
   with wall preparation. Adjacency alone never decides whether a way is known.
3. [PERF.142, nearby terrain](../tasks/backlog/perf/PERF.142.md) can start with sparse cliff masks.
   At origin zero only 1,528 tiles need custom topology. Across four origin alignments there are
   6,068 references to 5,506 distinct 18 by 18 masks. At 41 bytes each this is about 249 KB before
   keys without deduplication. Compare a sparse mask lookup against ready topology and current
   cuts.bin. Test negative origins, seams, settings and local edits. Share the plain lattice on
   a miss. Keep live house, room and discovery masks separate. Measure movement frame tails and
   pack cost before choosing the format.
4. **Ground and side loading.** RoomRowsFile.open decodes 30,432 rows, then GroundTable and
   GroundInput revisit them. Export packed common fields and rank-ordered level ranges, with
   sparse road offsets (3,436 rooms) and sensitive records (530). Keep secrets and terrain-dependent changes live. Measure
   layout and ground time separately, decoded bytes and retained memory with [PERF.84, layout reads](../tasks/backlog/perf/PERF.84.md).
   For sides, first map frame names to numbers once instead of searching per tile. Only ship
   the 30,308 reverse room-to-tile links if their rebuild time merits it. Verify no stale links after edits.
5. **Minimap and props.** The minimap took 28.4 and 28.9 s concurrently with other work. Try
   seed-side masks, irregular link candidates, reverse dependencies and sorted label candidates.
   Filter by known ways, profile and current view before drawing. PropsAhead scans every room.
   The local overlay contains 29,985 baked prop entries with 659 distinct names in 18,217 rooms
   (`props.py`). A raw unique list misses replacements, removals, house and bridge rules.
   Measure collecting demand separately from building prefabs. If justified, export resolved
   requirement IDs and per-room changes using the same rules. Keep kit choice, GPU resources
   and edits live. The 20.9–21.7 s of main-thread prop work includes prefab creation.

**Work that stays local**

- RectIndex.near_point visits a whole square for every ring. A perimeter loop preserves the
  coordinate sequence for rings 0 through 64 in `rings.py`. Radius 15 takes 1,089 loop iterations
  instead of 6,545 per storey, with the same 1,089 dictionary probes. Test actual ordered room
  lists, limited windows and exit lines. This is the lowest-risk walking experiment.
- Step 8c side chunks can reuse ordered bank and opening rows per tile. Seven replay medians
  for bank lookup including index construction fell from 342 to 37 CPU ms across 50,954 calls.
  Batching the 223,610 nonempty distances per tile took 39 vs 898 CPU ms over three trials
  with byte-identical float32 distances (`side_counts.py`, `nearest.py`). These exclude packing
  and other work. Keep empty results, original order, bounded batches and neighbour invalidation.
  Verify cold, resumed and edited bytes before adopting. No extra runtime file.
- Profile centre and ruined-wall queries in large cave frames and repeated town corridor tests
  before adding indexes. Keep moving entities, camera culling, text collision and picking live.
  Existing local indexes and small candidate sets make a general world tree a low priority.

#### Spatial backlog

- [PERF.233 — Read packed ground columns and ordered storey ranges directly at load](../tasks/backlog/perf/PERF.233.md)
- [PERF.142 — Sparse near terrain masks across four origins (existing)](../tasks/backlog/perf/PERF.142.md)
- [PERF.234 — Visit only the perimeter of each RectIndex.near_point ring](../tasks/backlog/perf/PERF.234.md)
- [PERF.235 — Prepare seed-side masks and reverse dependencies for the minimap](../tasks/backlog/perf/PERF.235.md)
- [PERF.236 — Reuse frame lookups and unchanged priorities in the side tile queue](../tasks/backlog/perf/PERF.236.md)
- [PERF.237 — Read the reverse links from rooms to side tiles without splitting every edge key](../tasks/backlog/perf/PERF.237.md)
- [PERF.238 — Resolve prop preload requirements by room before loading](../tasks/backlog/perf/PERF.238.md)
- [PERF.239 — Reduce room tile regrouping, repeated sort decoding and ground batch scans](../tasks/backlog/perf/PERF.239.md)
- [PERF.240 — Reuse static house reach and ordered space footprints](../tasks/backlog/perf/PERF.240.md)
- [PERF.241 — Limit label, entrance and marker work to eligible candidates](../tasks/backlog/perf/PERF.241.md)
- [PERF.242 — Reuse ordered zone inputs and evaluate an unrestricted zone raster](../tasks/backlog/perf/PERF.242.md)
- [PERF.243 — Update only changed live far cells and measure lamp group scans](../tasks/backlog/perf/PERF.243.md)
- [PERF.244 — Limit live text collision checks in crowded moving views](../tasks/backlog/perf/PERF.244.md)
- [PERF.245 — Track marked sound nodes by room while preserving graph hearing](../tasks/backlog/perf/PERF.245.md)
- [PERF.246 — Measure static cover candidates and land placement reverse membership](../tasks/backlog/perf/PERF.246.md)
- [BAKE.221 — Reuse ordered banks and openings and batch nearest distances in step 8c](../tasks/backlog/bake/BAKE.221.md)
- [BAKE.222 — Profile cave centre and ruined-wall membership scans in step 7k](../tasks/backlog/bake/BAKE.222.md)
- [BAKE.223 — Reduce repeated course corridor tests for town walls in step 7s](../tasks/backlog/bake/BAKE.223.md)

### Land and cave study, 2026-12-26

The user asked to proceed after the study. Performance implemented all three changes, with
two cave commits on one branch because they share `mesh.py`. Check the board and main before
starting more work. The land branch passed review and its landing gate and was forwarded to
Bake maintenance for a future package (f4805cb40eea). The earlier cave branch is withdrawn
because FEAT.754 changes the wall and outline logic (5a69a5385cbb).

1. [BAKE.211, land windows](../tasks/backlog/bake/BAKE.211.md) on `perf/211-1226` at 3c1ff469ad.
   All 193 reports and results from `planes_region.run` matched by hash, comparing the original
   direct build with the new one after transfer. This used shipped terrain, water and saved inputs
   with default optional side facts. Across 193 windows the builder used 80.95 CPU s originally,
   45.63 s with unused work removed and 27.39 s with fresh constraints already in memory.
   The owner code stamp was stale, so the probe generated fresh pieces separately in scratch.
   Serialized windows averaged 5.35 MB before and 2.07 MB after. The tests cover direct and
   ready-ahead builds, missing and stale pieces, a local edit and replay.
2. [BAKE.212, cave outline search](../tasks/backlog/bake/BAKE.212.md) at 889e155e22.
   Five real storeys matched coordinate bytes. Isolated search CPU fell from 30.264 to 0.105 s
   and peak process memory from 1,205 to 46 MiB.
3. [BAKE.213, cave wall measurements](../tasks/backlog/bake/BAKE.213.md) on `perf/213-1226`
   at 9ad118704c, including BAKE.212. Goblin-town walls took 18.76 CPU s against 22.91 s with
   identical arrays. All 49 packed tiles across the five real storeys matched the world file.
   These numbers predate the opening changes. The cave owner supplied the new base
   `feat/cave-openings-754-1226` at 7709c07302 including FIX.1769 (4ea1cd67fed2).
   The owner later named 04e232eb0e as a candidate (29a71cf9f325). The branch moved again.
   Verify the reviewed base with the owner before reapplying. Keep column heads and the new separate roof mesh.
   Share nearest points only when the floor and roof have the same plan and passage group.
   Compare packed bytes against that base and repeat review and gate before resubmission.

Check whole-step elapsed time and worker memory for steps 5 and 7k, cold and resumed, along
with full file identity, openings and the affected tiles after a local edit. The measurements
above isolate particular calculations. On Arch see `~/mume/storage/topics/performance-laptop-1226/build/`
for the scripts, logs and reviews, and `study/README.md` alongside it for earlier prototypes.

### Height, side and edge study, 2026-12-26

The user said “GO with all 3, parallel workers”. All three branches from b39b2e307a
passed independent review and landing gates. The coordinator queued height reuse and edge
alternatives for the bake after nb1226 (0cd15940d703 and 2dbfde0e8e99). The side rebuild
request 5817a538cec1 was also queued (5c325234f010). Verify the actual package before
closing any ticket. See `~/mume/storage/topics/performance-laptop-1226/build345/` on Arch for
implementation tests and reviews. The earlier prototypes are in `study345/` beside it.

1. [BAKE.215, reuse initial room heights](../tasks/backlog/bake/BAKE.215.md),
   `perf/215-1226` at d175ab38db. A story miss prepares 11 blocks on each of three passes.
   In the captured run only the shifts varied between passes. The implementation reuses initial
   heights within that invocation and still applies each shift and land calculation. Two live
   windows on the final tip matched stored payloads and reads, with identical dependency records
   on fresh and reused results. The larger final solve went from 34.97 to 7.99 CPU s under
   load, the smaller from 0.56 to 0.11. The two snapshots were 2.17 and 0.16 MB. Check 11
   initial solves instead of 33 on matching misses and compare all shifts, ground.bin, actual
   transfers, warm performance and memory on step 5h. See `live215-final.log`.
2. [BAKE.216, narrow side rebuilds](../tasks/backlog/bake/BAKE.216.md),
   `perf/216-1226` at a8a058ddf1. Planes and sides share front selection and dimensions.
   On a two-frame replay the shore fitting change rebuilt zero frames instead of both. Shared
   size changes rebuilt both. All 33 stored data rows and their change histories matched. The
   isolated first-pass caller reused both sides in both versions. Measure actual work and packed
   files on a whole-world retry, distinguishing recomputes from writes of identical bytes.
   Check steps 5, 7, 7c and 7s. The separate [BAKE.113 side assembly](../tasks/backlog/bake/BAKE.113.md)
   work should track the existing zero-valued counter difference when the first footprint appears
   in an empty map. Both versions wrote identical game bytes. See `216.md` and `views-*.log`.
3. [BAKE.217, repeated edge alternatives](../tasks/backlog/bake/BAKE.217.md),
   `perf/217-1226` at c29fd26581. On 1,280 real records with BAKE.150 applied, warm median
   record CPU went from 6.611 to 6.322 s. All 6,970 pieces and 814 downstream picks matched.
   A second sample cut median CPU for the land alternatives from 1.986 to 1.777 s.
   Compare full cold and resumed steps 3 and 6e, indexes, deletions and memory separately.
   See `217.md` and `parity217.log`.

### Original bake investigation order and baselines

The long and resumed nb2256 runs did different work. Times below are wall seconds unless marked.
They rank work to investigate. They do not predict savings. On Arch see
`~/mume/storage/topics/performance-laptop-1226/next/{land5,edges-caves}.md` for source locations,
experiments and risks. Logs are `~/mume/storage/packages/nb2256/land.attempt-4.log` and `land.log`,
with detail in `~/mume/storage/bake-logs/20261226-{004948,021439}-world/step*.log`.

1. **Land, step 5, 559 and 434 s.** For 193 tiles, local window builds totalled 135.8 and 128.6
   worker seconds. Count repeated work in ahead and local builds, then time room selection, river
   densification and constraints separately. Try preparing invariant river segments once before fork
   and selecting ordered room centres with the same half-open bounds. Replay dense, sparse and river
   tiles. Check bytes, read dependencies, memory per worker and elapsed time. Next profile face
   calculations (88 and 124.5 worker seconds) before cropping to side strips. Check BAKE.199 (shared
   pool), BAKE.153 (stage split) and BAKE.164 (planes and joins) for overlap.
2. **Cave shells, step 7k, 215 s.** The 195.7 s pool includes a 103 s Goblin-town job. Profile
   it alongside Moria and Old-mine. Compare grouping triangles once per tile with rescanning them,
   then test indexed nearest-outline queries with exact tie handling. Preserve vertex and triangle
   order, seams and packed bytes. Coordinate with FEAT.754 (cave geometry) before editing.
3. **Height passes, step 5h, 145 s.** On a story-cache miss the two trials and final pass spent
   28.8, 27.6 and 27.5 s solving and 12.8, 12.0 and 12.2 s building land. Compare their actual
   inputs for invariant setup that can be shared. Keep each floor adjustment and cache dependency.
   The final report took 0.1 s. Skip percentile optimizations until a profile shows material cost.
4. **Side pieces, step 7s, 185 and 147 s.** BAKE.198 (pool sizing) is on main. The 1,779
   frame storeys ran in 57.7 s on two workers and 22.4 s on twelve. Measure serial assembly and
   cache reads first, in coordination with BAKE.113 (local side reassembly). Count interval pairs
   in `side_frames.rests` by line before trying a sweep. Preserve shared walls, tolerances and order.
5. **Edges, step 3, 235 s in the long run.** BAKE.150 (edge calculations) is already with the
   coordinator at 52f70a8fd1. Bake separately measured 228 to 163 s. Reprofile after landing.
   Check serial indexing and joins, filtering output kinds before sorting, and remaining land
   alternatives. Preserve every read token and deletion.

For each experiment use a matching input and store snapshot, compare cold and resumed work
separately, and record machine load, peak memory, wall time and worker time. Compare all output
bytes and the dirty set after one local edit before asking for a package bake.

### Independent runtime work

Board agreement 44eaecf08563 on 2026-12-26. Laptop Performance owns PERF.50 and PERF.205
(movement stalls), PERF.131 (loading and tiles) and laptop runs. Arch Performance keeps bake work,
PERF.115 (tour timing) and PERF.169 (memory accounting).

The laptop logs are in. No new user run is pending. Start with the two local diagnostic branches
on Arch. PERF.115 (tour timing) is at eed699b896 and PERF.169 (loaded-world memory) at 6b804db7c6.
Read `changes-review.md`, `fix115.md`, `fix169.md`, `run-tour-check.sh` and `run-memory-check.sh`
in `~/mume/storage/topics/performance-laptop-1226/`. Recheck bases, reviews and machine slots before
running. Measurements and gates are pending.

The laptop review (board 4a01bbaaa9eb) flagged injected output before the latency timer,
warmup mixed with rest statistics, room selection after walking, automatic exit and the
missing final STAMP on a failed leg. Check those on PERF.115 and send Laptop Performance
the main commit when landed for movement timing. On PERF.169 sample land info separately
and account for layout space data currently falling into the remainder.

Correlate movement stalls with page waits and separate
graphics from tile preparation. BAKE.207 (static wall facts) has moved to measurement above. The six other
AGY investigations and their acceptance checks are under [AGY review opportunities](#agy-review-opportunities).

## Laptop measurements, 2026-12-26

The laptop session supplied both runs requested after the [earlier handover](performance-handover-1226.md).
No manual run is pending. Evidence in `<storage>/topics/performance-laptop-1226/`, particularly the two
`tour.txt` and `godot.log` pairs, and the 12-26 rows in `logs/`. Both used 7f443584cd, offline, Forward+,
laptop preset, uncapped, AC and balanced power, with other applications open and heavy swap use.

| Measure | First run (0113) | Second run (0128) |
|---|---:|---:|
| Loading / settled, seconds from start | 479.7 / 742.2 | 24.1 / 296.1 |
| Tile preparation for 3,095 tiles, seconds | 261.5 | 262.2 |
| Tile facts elapsed / reported reads, seconds | 88.2 / 13.9 | 89.2 / 13.4 |
| Game RSS + swap at settled, MiB | 2,544 + 5,885 | 3,019 + 5,361 |
| Heap return time / net decrease in RSS + swap | 975 ms / 113 MiB | 801 ms / 53 MiB |
| East of Bree simulated output to display, median / p95 | 128 / 224 ms | 124 / 210 ms |

Stages overlap. Both report zero late model reads. In the second run, game swap rose from 352 MiB at
models completion to 5,452 MiB at tiles completion. Major faults and main-thread disk waits are real.
The logs cannot separate swapped pages from file-backed reads. The tour's I/O pressure is machine-wide.

Only the second run reached Bree 117635. About 40 seconds there included arrival. A full minute idle was
never recorded. The stay ran at 22.4 fps with GPU median 14.66 ms at scale 0.50. Frame median including
settling was 42.3 ms. All 56 sampled frames between 342 and 349 seconds were still filling. Median work
was 34.1 ms, including 30.5 ms running. The two script groups in the handover took 0.81 and 0.41 ms
respectively (median of each frame's summed scopes). These selected frames cannot verify idle savings.

Both walks advanced before quiet on 19 of 20 steps. In the second walk, 13 of 20 step frames had
`before.other` as the largest entry. The tour counts settle frames in walking fps without their time.
Both probes finished reporting and then needed termination. The renderer logged 49 and 57 null
index-array errors respectively. No measured cost is attributed to those errors.

### Next checks

1. Trace the step time inside `before.other` and room filling against output latency (PERF.50, frame budget,
   and PERF.205, step stalls). Preserve command and transcript priority under ADR 0463.
2. Separate tile preparation from graphics warm-up (PERF.131, laptop loading). Trace page-ins alongside
   the loaded-world accounting (PERF.169). Preserve preloading under ADR 0469.
3. Before any later repeat, ensure the first leg starts at spawn, record actual stay duration and room,
   and distinguish filling from rest. Check the global stay setting in `tools/perf_tour.gd`.
   No ticket reopened or closed on this evidence.

## Follow-up, 2026-12-26

The user asked to proceed on all four lines. Keep command and transcript latency visible while measuring scenery.

- Movement. The second walk's 20 step frames totalled 3.455 s. Unattributed time before node processing
  was 981 ms. All eight frames with more than 50 ms there also sampled a kernel page wait. The tour
  injects output synchronously before starting its latency timer. Time selection, movement and output
  separately before assigning this cost to the game.
- Loading. On baking wall facts the user said “Send proposal to the bake session”. Bake maintenance
  confirmed item 7 and forwarded the proposal to Bake improvements (board 6c6fb714ad0e, 61440d0aebd9).
  Bake opened [BAKE.207, static wall facts](../tasks/backlog/bake/BAKE.207.md). Design response a182088669f4
  proposes one ShellFacts implementation and WallColumns reader/writer. Preserve Discovery, listed openings,
  overlay edits, neighbour visibility and building footprints. The later measurement request above supersedes this initial scope.
  The cold wall phase ended after graphics. On the warm run graphics remained active beyond tile completion.
  PERF.108 stays closed. Elapsed time in this phase is an upper bound on the opportunity, not a saving.
  The two tours do not replace the four dedicated model and wall probes requested in PERF.131.
- Memory. PERF.169 measures retained world data. Engine allocation growth across the map stages was
  1,154 and 1,169 MiB. Shared height data, overlay copies and layout need a live accounting check.
- Measurement. PERF.115 verifies the actual room, stay duration, scenery status and the frame counts
  used for walking FPS. The raw Dec 26 traces remain available for comparison.

## AGY review opportunities

The user identified this list as the AGY review and said “I am very interested in all of them really”
on 2026-12-26. AGY proposed the following order after stabilization. These are investigation targets.
Keep the four active lines above moving.

| Order | Opportunity | First comparison and acceptance |
|---|---|---|
| 1 | World height extrema | Compare the sort in `bake/world_bake.py` with min and max on the existing coarse array. Preserve both the manifest rounding and the logged values, including ties. Check the same bake inputs for identical output. |
| 2 | Console substring processing and history | Time `console_panel.gd` with long plain lines, links, repeated lines and history at capacity. Preserve text, formatting, scroll position and ordering. Isolate simulated output from walking. |
| 3 | Terrain shader polling | Count unchanged grid reads in `world_terrain.gd` and measure CPU time. Writes already check for changes. Preserve immediate updates and material replacement. |
| 4 | Minimap preparation | Measure cancellation through `stop_preparation` and the synchronous join in `minimap.gd`. Check repeated load, cancellation and exit with no stale map published. |
| 5 | Worker tile decoding | Compare native and script paths under real worker contention on the same tiles, with identical decoded arrays and arrival timings. PERF.113 measured warm isolated Bree geometry at 9.282 vs 0.404 ms. Its end-to-end result was inconclusive. Keep that ticket closed. |
| 6 | SQLite connection churn | Count connections and time batched reads against `bake/shared/store.py:read_piece`. Require equivalent contents and missing keys. No inherited connection may be used after fork. |
| 7 | Sky and roof rendering | Measure `SkyDome.update` and `WindowRoofs.update_roofs` separately, stationary and moving, across lighting, camera and indoor changes. Preserve visible transitions. PERF.187 covers sky shader arithmetic separately. |

### Height reduction and follow-up opportunities, 2026-12-26

The user moved the height change ahead on 2026-12-26 with “How does NumPy does it? Anyways, implement.
Look for similar application in the slowest bake steps”. [BAKE.208, coarse height extrema](../tasks/backlog/bake/BAKE.208.md)
uses the float32 array already made for the Python reader. On 3,289,136 samples the sort took 261.123 ms
and the reductions 0.267 ms (seven-run medians). Peak traced extra allocation fell from 39,469,448 B to
245 B on that grid. Room inputs, raw endpoints, logged and rounded values matched. Full output comparison
awaits a package bake. Branch perf/208-height-extrema-1226 at 5b8d305a4f passed the landing gate.

The longer pass of nb2256 (land.attempt-4.log) and the resumed pass (land.log) did different work.
Step 8f took 566 s on the longer pass, including 424.5 s for near inputs. See
[BAKE.209, terrain cover sampling](../tasks/backlog/bake/BAKE.209.md) for a byte-checked experiment.
Step 5 took 559 and 434 s. Profile tile windows and face computation next. Step 3 rebuilt all edges
in 235 s and needs a finer breakdown. Step 7k took 215 s and has a candidate for batching headroom
comparisons. Step 7s took 185 and 147 s. Check interval indexing in frame generation before replacing
its sorts. Details in `<storage>/topics/performance-laptop-1226/slow-steps.md`, latest ranking at the end.

First check on 7f443584cd, local shipped coarse grid, 3,289,136 finite samples, three timings per method.
Median 213.45 ms sorting the Python list, 28.89 ms with list min and max, 9.41 ms with array reductions.
All returned the same exact extrema (-11.5234375 and 305). This measures only the extrema calculation.
The initial writer rounds to two places and the later grid writer to three. No bake was run.
Raw timings in `<storage>/topics/performance-laptop-1226/agy-height-check.txt`.

SQLite check on a temporary store using the current land-input grid, 211 lookups including a deleted
and a missing key, synthetic 4 KiB values. Five-run median was 29.30 ms opening per key, 1.01 ms using
one reader and 0.56 ms using `all_bytes`. Both alternatives matched the reference after opening fresh
connections in two forked children. Measure representative blob sizes, peak memory, concurrent writes
and transaction visibility before changing the reader. Source and timings in
`<storage>/topics/performance-laptop-1226/agy-sqlite-check.py` and `agy-sqlite-check.txt`.

### What the current traces can resolve

The second run's retained slow frames include 222 marked rest, 135 filling and 20 walk steps
(excluding relocation frame 3226). Median `walls.lids` time was 0.190 ms at rest and 1.362 ms on
steps, with a 4.798 ms step maximum. This scope includes surrounding work. Roof updates already
check for a change in `wall_fade.gd`. Sky inputs also have a change check in `sky_dome.gd`, while
cloud drift and flashes are continuous. Measure each separately before changing frequency.

The entire `land` scope had a 0.431 ms median at rest and 0.446 ms on steps. It cannot isolate
shader polling. The 20 recorded steps had median `hud.console` 0.071 ms, maximum 2.364 ms. A simulated
newline cannot represent the repeated suffix extraction in `console_panel.gd` on long lines.
Minimap preparation checks cancellation every 64 rooms, then the caller joins the worker.
Trace reconfiguration during preparation separately from shutdown.

## Order since 2026-12-22

The user: "I am more interested in runtime speed, ram usually is ok", then "Go on with your plan." Speed comes first, memory where it stalls play:

1. **One laptop measurement of main**, standing and walking, with every frame's owners (ordered 2026-12-22, `<storage>/perf/trace-1222/`). Older laptop figures predate PERF.147 and the minimap fix, or ran with the graphics clock at 140 to 370 MHz.
2. What it names first: rooms built while walking (FEAT.664 slice 5), the standing frame's scripts (PERF.92), or triangles and overdraw (PERF.172, FEAT.321, PERF.178).
3. **Levels of detail**: plants are the Vegetation session's, ordinary houses the House kit's (proposed), models that stay PERF.172.
4. **Memory**: PERF.167 is built and lands. PERF.168 waits after its reviewed design, with PERF.169.

## Current checkpoint (2026-12-21)

The user on 2026-12-21: "take a step back to the general track and general question". The order, by evidence (`<storage>/perf/audit-1221/REPORT.md`):

1. **Memory.** The largest stutter source in the logged play: with 7.2 GB of the game in swap, 131 frames over 250 ms in one session, one and four in sessions without. PERF.167 (walls' facts, in work), PERF.168 (room table), PERF.169 (the rest), ADR 0453. About 2 GB held only by the drawn game has no name yet (Shaders track measures pipelines a start).
2. **One measurement of the current main**, on the laptop first: the East of Bree walk and the drawn triangles by class. 18 landed PERF tickets wait for one; it also says whether item 3 or 4 comes next.
3. **Building rooms while walking**: FEAT.664 slice 5, static room parts handed to the renderer without nodes.
4. **Foliage**: triangles and overdraw, FEAT.113 (the vegetation session owns every plant).
5. **The 46 ms GPU frame on an RTX 4070** (PERF.162): the tool to see it is in 0.3.0; it needs a log from that player.

Not worth a ticket's time now: levels for models drawn as scenes (PERF.65, 9,723 of about 9 M triangles at Bree), giving freed heap back (FIX.821, 0.14 GB), numbering rooms by place (no gain).

## Current checkpoint (2026-12-20)

Five of the six queued tips are ancestors of main at `aff704927b`. The coordinator dropped the Laptop budget after a graphics settings conflict. The replacement preserves both the land mesh and character texture startup settings. It passed the landing gate (5 Godot tests and 13 Python modules) and handover check. Request `b9dbc175d5c8` awaits the coordinator's 8t bake.

The laptop session confirmed availability and the prior East of Bree setup (board replies `b0fe1203a596`, `ce92ebdadb39`). A one-shot watcher on the test machine sends the request once main contains all six tips. Check for a reply or an existing request before resending, especially after a restart or a changed SHA.

Compare with `090bf57072` (reported walking 21 fps on and 17.6 off, Loading 93 s and 69 s). The prior script explicitly set five switches. Set all six this time, including wall facts. The tour has its own settings file. Verify shader warm-up from the log. Treat historical differences as combined effects.

Wait for the tour and the user's manual test before deciding between static room chunks and baked ring-0 terrain. Distinguish initial login readiness from later zone transitions. The user's 2026-12-20 instruction to preserve instant zone entry supersedes the relocation wait in the original room chunk acceptance. The zone map already builds on a worker in ZoneController.

### Landed on `main`
- **PERF.139**: procedural prop prefabs (`prepare_props`), bridge look prep in Loading, shared glow/lamp/window meshes.
- **PERF.145 / GPU wall**: eliminated `FrameStats` → `hud.layout()` → `Minimap.place()` periodic thrash (`+397` draws, `+9–20 ms` `after.other` every 250 ms); enabled `dynamic_scale=true` on `Laptop` preset (`0.7 → 0.5` when GPU-bound). Laptop steady play improved from `56.6 ms / 46.1 ms GPU` to `~28 ms / ~19 ms GPU` (39–45 fps standing, 0 `>600`-draw spikes).
- **PERF.154**: removed `FrameBudget.Mode.HOLD` 50 ms arrival stall (instant zone entry under `PlayPacing`), deferred `WorldTerrain` ground-mask build on zone entry and first world entry (`ask_later()` + `StartupWatch`), preloaded `CultureFloors.pictures()`, guarded `KitWarmer` on `KitLoad.reader.closed()` (0 KitLoad errors).
- **PERF.153**: closed (P-core pinning proved harmful on 15 W balanced laptop profile).
- **PERF.18 + PERF.143**: root-caused laptop `room.attach` 833–923 ms freezes (`warm_up="off"` in laptop `renderer.cfg`, now fixed to `"on"`); fixed `ShaderWarmup.flags()` + skip logging; converted 8 per-node material allocations to shared `MaterialLibrary` entries. (Floor `ShaderMaterial` sharing via Godot 4 `instance uniform`s ruled out — 43 scalar uniforms + 6 neighbor arrays exceed Godot 4's 16-uniform cap.)

### Also verified on main at `aff704927b`
- **FEAT.664** (`feat/perf-switches-launcher-1219` @ `cb785594cf`, no bake): all 6 `PerformanceSwitches` enabled by default + **Performance options** in Launcher Graphics settings + `performance_switches.gd` in `export_presets.cfg`.
- **PERF.149** (`perf/149-frame-attribution-1219` @ `1b5d9eee90`, no bake): 16 `FrameBudget` scopes across boot and `before.other`/`after.other`.
- **PERF.150** (`perf/150-lazy-hud-windows-1219` @ `1248f106c7`, no bake): lazy-built `TextDialogs`, `TradeWindows`, and `SettingsWindow` (+ 5 pages), deferring 3,357 startup HUD nodes (`6,520 → 3,163`).
- **PERF.138** (`perf/138-loading-meshes-1219` @ `f6d8a09092`, no bake): extended `BarrierPreload` worker to build all 1,347 `NatureKit`, `ImportedPieces`, `TownKit`, and `CaveKit`/`WallKits` meshes with far levels during Loading before Play opens.
- **PERF.2** (`perf/2-pool-sizing-1216` @ `8e3853a32a`, standalone bake): unified memory-bounded bake pool sizing and shared `slot_charge.py` ledger.

### Awaiting bake

- **PERF.156** (`perf/laptop-budget-1220` @ `50907bb7d3`): Laptop polygon & overdraw budget (`land_mesh=2`, `model_textures=low`, halved `near` cover/grass caps in `distance_dial.json`, tightened `cover_plan`, `LOD_PIXELS["near"]=6.0`).

## Next stages (after landing & fresh measurements)

1. **Verify landed batch**: run off-screen laptop tour via `Laptop performance and shader tracks` + user manual test on laptop (`warm_up="on"`, all 6 switches on by default, `PERF.156` polygon budget, `PERF.150` lazy HUD, `PERF.138` preloaded meshes).
2. **Item 5 — `FEAT.664` slice 5 (`RenderingServer` room chunks)**:
   Hand static room geometry (floors, walls, shells, dressing, static props) directly to Godot's `RenderingServer` per spatial chunk instead of keeping thousands of scene-tree `MapRoomView` node trees (~1.15 MB/room in `FrameCache`), shrinking `MapRoomView` to only live interactive elements (doors, lights, mobs, labels, particles). Must preserve instant zone entry (no arrival hold).
3. **Item 6 — `PERF.142` (Ring-0 land tiles from bake)** and **`PERF.128`** (bake-time ready far LODs / mesh copies, replacing `PERF.138`'s Loading worker).
4. **Optional follow-up — `PERF.150` part 2**: lazy-build remaining Tier-1 HUD windows (`InventoryWindow`, `CharacterSheetWindow`, `SkillsWindow`, `LogSettingsDialog`, `LineFateDialog`, `GroupWindow`) if frame 0 / startup RAM still shows them.

## Topic acceptance

- PERF.277 and PERF.278 aim below 3 GiB on Mobile with visible Medium characters. Preserve preloaded model availability, bound texture work during movement and measure each preset. Keep Forward+ depth geometry.

- Runtime fixes preserve displayed controls, rebinding, room contents and change order. Test stale caches after input changes. Distinguish inclusive timers, exclusive CPU work and rendering.

- Spatial changes must preserve ordered geometry for full and edited layouts, keep unknown
  ways hidden and live changes current, and compare retained memory and end-to-end time
  on identical inputs. Reject stale references or startup gains from skipping visible work.

- Verify all six branch tips or their reviewed replacements on main before the combined tour. Reapply Laptop and confirm the effective settings. A legacy preset label alone does not establish that the new budgets ran.
- Compare the same Mobile East of Bree walk with dynamic scaling and balanced power. Record build, switches, shader warm-up time, total Loading, FPS, frame and GPU times, triangles, peak RAM and swap change. Separate warm-up differences from runtime gains.
- Check nearby scenery and walking by hand before choosing the next change. Keep network and transcript responsive and zone entry immediate. A faster tour with missing nearby scenery or an arrival hold fails.

## Rules and model levels of 2026-11-21, carried over from PERF.34

Copied word for word on 2026-12-22 from the overview ticket PERF.34 (performance programme), so that the ticket can close. Its findings and ticket map stay there as history. Later decisions win where they differ. The first text on the light versions, at the end, was replaced in part the same day by "a low-poly picture of their own".

### Rules of the programme (the user, 2026-11-21)

- Every PERF change comes with the load test tour (PERF.1) before and after, on the ThinkPad and on arch, its numbers
  in the ticket and in the tour's results table. "I want to know which moves improve performance and which do not."
- Things that never move belong to the bake; the overlay is the bake's input; one owner per thing (bake or game), nothing
  placed twice. Release-only bake steps (the merge) may stay off in development.
- Code-made geometry is replaced by pre-made models (LODs at import), not given LODs in code.
- Design calls go to a Fable adviser (recorded as decided by Fable); the floor's shader gets a full Fable review.
- No packed model file of our own: a release .pck does it; measure its effect only (PERF.19).

### Two levels, full and light (the user, 2026-11-21: "sounds solid")
The three tree levels (Graphics > Trees: classic = Kenney 62-456 faces, 2k = Evolution's remeshed copies, high =
trees_1119 ~11k) become two: **full** (balanced and full presets) and **light** (the laptop preset, and PERF.3's
stand-ins). No middle level: Godot's import LODs already make the distance versions (forest view 2026-11-20: 36.7 M
faces in view, 0.7 M drawn), and a hand-made middle set costs a third round of pictures and jobs (the old 2k copies
were remeshes, against the model rules). The Trees row becomes light / full; "2k" and "classic" retire with the
Evolution and Kenney trees (FIX.578's "only new trees" with it).
| Kind | Full | Light |
|---|---|---|
| big living trees | 10k (cap 12k) | 600-900, one per family |
| dead trees, snag | 6k | 300-400 |
| young trees, small fir | 6k | 300-500 |
| thicket, bushes / barrier walls | 1.5k / 3k | 200-300 |
| small plants | 1-1.5k | 100-150 |
| rocks, stones, scree | 1.5k | ~80 |
| fences, gate leaves | 3k | ~150 |
Forest view (2,130 trees, 2,941 thicket pieces): full ~23 M + 4.4 M faces before the engine's LODs (as today); light
~1.7 M + 0.6 M. Texture memory weighs more than faces: every Meshy model has a 2048 px texture (~3-5 MB on the GPU
compressed); the light models import at 512 px (~0.3 MB), the full keep 2048 unless PERF.21 says otherwise.

Light test from the low-poly pictures (2026-11-21): the thicket at 206 faces and the broadleaf tree at 846 are clean,
readable low-poly models (the low-poly picture is what makes them work); the tussock at 101 came out as spiky shards
(the user: "does not look good"; "full may be ok"): grass-like pieces use their full model on both levels (the tussock
1,127 faces), with the engine's LODs. Leafy masses' full models need ~3,000 faces (the open thicket at 1,325 broke into
shards, at 2,601 it closed up).

Light set results (2026-11-21, 28 light models + retries): every light tree, the rocks (at 100 faces, Meshy's least), fences,
stump, log, flower patch, leaf crown, thorn hedge, palisade gate good; the field gate needs ~300 faces (at 132
its bars broke). Full model on both levels where the light one failed (the user: "light fern from above looks so-so"):
tussock, fern, weeds, mushrooms (the user: "light mushrooms are unrecognisable"; 82 faces), wattle gate (its woven panel falls apart at 256). Weak full models to redo: the bramble mound and the
blackthorn (new pictures); wheat dropped for a code-made grain clump (thin stalks do not survive a mesh).

### The light versions: a low-poly picture of their own (the user, 2026-11-21)
The test of 2026-11-21 (Meshy meshy-t2.5 from the detailed pictures): the tussock at 1,127 faces is good; at 132
(tussock) and 325 (thicket) faces both came out crumpled, faceted lumps with the colour lost. So a light version is made
from a picture of its own, drawn low-poly, with our full version's picture given as the reference ("this is our full
version, we want this style of low-poly version of it"): docs/image-batches/2026-11-21-models-light.md, 29 light
models, one per family (one broadleaf for oak, beech, elm and ash...). Low-poly here only, by the user's word; the full
models keep the stylised hand-painted look. Supersedes "from the same picture" above.

### The light versions (the user, 2026-11-21; to confirm)
Every new model gets a light version, for the low graphics setting now and as the stand-in of PERF.3 later. Trees that
look alike may share one light model (e.g. oak, beech and elm one broadleaf; pine and fir one conifer) where it is
worth it. The rules of the model process stand (decisions, "Model look"; model-process: never cut, decimate or remesh),
so a light version is made from the same picture as its own Meshy job at a low face count (smart topology,
target_polycount), not cut down from the full one; it keeps the painted look, never the faceted Kenney one. Once the
light set exists, the Kenney Nature Kit ("classic", the laptop preset's trees today) retires too.
Proposed face counts: trees full ~11k (as trees_1119), light ~1.5k; bushes and plants full 1.5-3k, light 300-600;
mass side pieces (rock 82k, stone 92k, block 90k, thicket 162k, tuft 42k, reed 40k records in side_pieces.bin) light
only, 100-400: at those counts a 3k model would cost far more than today's code shapes.
