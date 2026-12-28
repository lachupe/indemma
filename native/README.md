# Fast rooms

"Fast rooms" controls the following features
- room tile mesh unpacking in C++ (below; ADR 0361)
- two plan workers.

It is on by default since 2026-10-10 (the user: "make fast rooms on by default, also use in tests where lots of data
loading is being done"); it landed off by default the same morning (merge 532cd276).

## Build on a fresh checkout

1. Install g++ and cmake. scons is not needed.
2. Run `tools/build_native.sh`. On the first run it fetches godot-cpp 10.0.0-stable into `native/godot-cpp/`. It builds
   Release with `-j4` and writes `native/bin/libband_body.so`.

The `.so` is not in git (S1, 2026-10-21): `tools/native_libs.py` puts the build for the current sources in place from the
cache in the git common dir, the git history or a new build (docs/setup.md, "The packs"); `tools/build_native.sh` keeps
each build in that cache.

## Switch it off

- It is on unless `./run.sh --no-fast-rooms` or `INDEMMA_FAST_ROOMS=0` (also `off`, `false`) says otherwise.
  `--fast-rooms` / `INDEMMA_FAST_ROOMS=1` still say on, and the flag wins over the environment.
- The start log has one line saying what is on, for example
  `fast rooms on: tile arrays C++, plan workers 2`.
- Each part keeps its own switch, and an explicit one wins over the bundle, on or off:
  - `--native-bands` / `INDEMMA_NATIVE_BANDS=0|1`;
  - `--plan-workers=N` / `INDEMMA_PLAN_WORKERS=N`.

## Where the library does not load

- No `.so`, another OS or CPU (only Linux x86_64 is built), or a web export: the tile arrays are unpacked by GDScript,
  which gives the same bytes. Nothing warns; the start line says why, for example
  `tile arrays GDScript (res://native/band_body.gdextension is missing)`. The workers still apply.
- The Web export preset leaves `native/` out (export_presets.cfg), and BandBodies does not try to load it on the web.
- `INDEMMA_NATIVE_LIBRARY=res://...` loads another `.gdextension` instead; a path that is not there is the missing
  library. `tests/native_fallback_smoke.gd` (fast tier) uses it.

## In the tests

- Every test runs with fast rooms on, as the game does; `INDEMMA_FAST_ROOMS=0` in the environment of a test run
  switches it off there too.
- A test that needs GDScript's path calls `fast_rooms_off()` (tests/test_support.gd) first: the serial tests whose time
  budgets were set without it (combat_timing, creature_entrances, instance_cache, instance_surround, local_spaces).
  `tile_store_smoke` compares both unpackers itself.

## What to compare in a window

Compare `--no-fast-rooms` against the default on the same route, with the power cable in:
- the "Built the land" ms per room;
- how it feels: hitches while walking and filling after a relocation;
- the ground and the room tiles must look the same.

The arrays are identical byte for byte in the tests, so any visible difference is a bug.

# The line engine (FEAT.456)

`LineEngineNode` (`native/mumecore_godot/src/line_engine_node.*`, in `libmumecore_godot`) is the GDExtension class over
indemma-libs' `mumeproto::LineEngine`: the player's gags, levels, marks, reactions and actions in one matcher. It replaced the
earlier gag and highlight matchers; there is no fallback where the library does not load.
`src/runtime/session/line_fates.gd` (`LineFates`) is the client's side; `tests/line_fates_smoke.gd` holds the behaviours.

# The MMapper core (ADRs 0170 and 0188)

`MumeCoreGodot` (`native/mumecore_godot/`, `native/bin/libmumecore_godot.so`, loaded by `native/mumecore_godot.gdextension`)
is MMapper's core library inside the game: telnet, GMCP, MCCP, MUME's XML and the `MMapper.*` packages, with no I/O of its own. It is a Node
with thin bindings of indemma-libs' `mumecore/src/core/MumeCore.h` (`mumecore/CORE-BACKEND.md` there): `connected()`, `disconnected()`,
`connection_failed(reason)`, `feed_from_mud(PackedByteArray)`, `take_to_mud() -> PackedByteArray`, `keep_from_mud(bool)` and `take_from_mud()` (MUME's bytes, exact, MCCP undone), `from_mud_at()` (the place of the next one it gives), `take_close_request()`,
`send_from_frontend(name, json)`, `type_line(line)`, `take_packages()` (an Array of `[name, json]`, with `{cause, from, to, since}` as a third element while the bytes are kept: the WebSocket frame
`name + " " + json`, the JSON left as text for the caller to parse as MumeLink does), `take_log()`, `tick(ms)`,
`next_timer_due_ms()` (-1 for none), `is_core()`. `CoreTransport` (src/runtime/session/core_transport.gd), the game link's
embedded transport, has one made, called and freed on its link thread (`LinkThread`, src/runtime/session/link_thread.gd,
PERF.90) with a StreamPeerTCP/StreamPeerTLS to MUME; `./run_core.sh` (or `./run.sh -- --link=embedded`)
starts the game on it (docs/current/session-and-protocol.md, "Two transports").

- **Recovery after an exception.** The binding reports the first failure once. `take_fault()` consumes the reason and
  leaves the stream disabled. The link still calls `disconnected()` or `connection_failed()` for teardown. On reopening
  the same core, `LinkThread` calls `begin_stream()` before draining old output and accepting new subscriptions.
  `connected()` signals that the socket is ready and cannot clear a fault from the current attempt.
- **One thread, one core.** The core is made on the node's first call, and every call must come from that thread: the
  link's own thread (`LinkThread`), which makes the node, calls it and frees it, never Godot's main thread. The node is
  never in the scene tree. Nothing blocks or calls back. One per process: a second node pushes an error and answers
  nothing.
- **Where it comes from.** `mumecore` in indemma-libs (github.com/lachupe/indemma-libs, ADR 0188; it left MMapper's
  `exp/core-backend`), a checkout named by `INDEMMA_LIBS_DIR` (default: `indemma-libs` beside the main checkout;
  `tools/native_libs.py libs-dir`). The CMake adds it with `WITH_STANDALONE=OFF INDEMMA_LIBS_TESTS=OFF` and
  `EXCLUDE_FROM_ALL` and links the static `mumecore` (on `mumetext` and `mumesync`); the core's part is always
  Release (its Debug adds ASan/UBSan and `_GLIBCXX_DEBUG`, another std ABI). Its first build fetches immer (a header
  library) when the system has none.
- **Build:** `tools/build_native.sh --only=mumecore_godot` (Qt 6 Core's development files, zlib, g++, cmake;
  `CMAKE_PREFIX_PATH` where Qt is not the system's). Build folder `native/build-mumecore/`. A plain
  `tools/build_native.sh` builds it too when the indemma-libs checkout is there and skips it with a line when not. The `.so`
  is not in git; `tools/native_libs.py` keys it by its sources, the indemma-libs checkout's tree and uncommitted diff, and
  Qt Core's version. A release builds it in a container with Qt Core linked in (`tools/release/native.sh`, ADRs 0182 and
  0189).
- **Qt at run time (a checkout's build).** It needs `libQt6Core.so.6` (and zlib); its RUNPATH is `$ORIGIN`, so a `libQt6Core.so.6` beside it wins
  over the system's. A Linux export copies the extension beside the game's binary: bundle `libQt6Core.so.6` there with ICU
  (`libicui18n`, `libicuuc`, `libicudata`) and whatever else `ldd` lists for that Qt build that the target may lack (on
  Arch: double-conversion, pcre2-16, b2, zstd, glib, systemd); nothing else of Qt, no plugins. libstdc++ is linked statically
  into the extension by godot-cpp.
- **Where it does not load** (not built, another OS, the web export, `INDEMMA_CORE_LIBRARY=res://...` naming a missing file):
  the link's Log in leaves it disconnected with the reason in `last_error`, the start-log line and the start window say
  so, nothing is printed as an error, and `./run.sh` (the WebSocket) runs as before; `./run_core.sh` refuses to start.
- **Godot loads it at start** where the `.so` is there (the editor lists every `.gdextension` in `.godot/extension_list.cfg`),
  so Qt Core is in every Godot process of such a checkout, as the other libraries are; the core itself is made only on use.
- **Checks:** `tests/mumecore_godot_smoke.gd` (fast, own Godot) feeds a recorded MUME session and checks the packages, MUME's
  close and a reopen; `tests/link_transports_smoke.gd` checks the WebSocket transport tells the same for the same frames,
  and the choice; without the library both check the quiet refusal and skip the rest.
- **Other platforms.** Windows: `mumecore_godot.dll`, cross-compiled with MinGW-w64 by `tools/release/native.sh
  --platform=windows`, Qt Core and the MinGW runtime linked in (ADR 0189); a checkout has no Windows build. macOS
  (commented in `native/mumecore_godot.gdextension`; not built yet, FEAT.426): godot-cpp's CMake with
  `CMAKE_OSX_ARCHITECTURES="arm64;x86_64"`; Qt 6 Core as a
  framework (the Qt online installer's universal kit; Homebrew's is one architecture), the dylib's rpath
  `@loader_path/../Frameworks` (or `@loader_path`), `QtCore.framework` copied into the app's `Frameworks` and signed with it
  (`macdeployqt` does it for an app; the extension needs it done by hand or by the export script).

# Native tile arrays

`NativeBands` (`native/band_body/`) unpacks a room tile's mesh arrays in C++ (`tile_arrays`, ADR 0361), called by
`RoomFill`. GDScript (`TileStore`) stays the fallback; the C++ is on by default with fast rooms (above).

## Build

- You need g++ and cmake. scons is not needed.
- Run `tools/build_native.sh` (`--clean` builds from scratch). It builds Release with `-j4` at nice 19.
- On the first run it clones godot-cpp **10.0.0-stable** from github.com/godotengine/godot-cpp into `native/godot-cpp/`
  (gitignored). It builds against that tag's 4.7 API, which equals the one 4.7.2 dumps. Set `GODOT_CPP_DIR` to use
  another checkout.
- The build folder is `native/build/` (gitignored).
- The library lands in `native/bin/libband_body.so`, and `native/band_body.gdextension` loads it. Only Linux x86_64 is built.
- The `.so` is **not in git** (S1): a checkout without a toolchain takes it from the build cache or the git history
  where its sources are those of the last tracked build, else runs GDScript. After changing
  `native/band_body/src/`, rebuild it (the build goes into the cache; commit the sources only).

## Switch it on

- `--native-bands` or `INDEMMA_NATIVE_BANDS=1`: the C++ unpacker.
- `--plan-workers=N` or `INDEMMA_PLAN_WORKERS=N` (1 to 3, default 1): the number of RoomPlans batches with the pool at once.
- Check that it loaded: the start log prints `native tiles: band_body 2 (tile arrays)`.
  If the library does not load, the start line says why and the game goes on with GDScript.

## Checks

- `tests/tile_store_smoke.gd` compares the C++ arrays with GDScript's byte for byte.

# Tracy (developer build)

`native/tracy/` is `MumeTracy`, Tracy's client for the zones of `Prof` (src/shared/core/prof.gd). It is built only by
`tools/build_tracy.sh` (into native/tracy/bin/, beside its own .gdignore so the editor never lists it) and loaded only
with `INDEMMA_TRACY=1`; `tools/build_native.sh`, `tools/native_libs.py` and the export know nothing of it. How to capture
and view: docs/manual/profiling.md.

## Crowd clearance (PERF.264)

Build with `tools/build_native.sh --only=band_body`. Crowd filtering runs by default
when native bands are enabled and provide the method. Set `INDEMMA_NATIVE_CROWD=0`
to disable the filter while retaining tile acceleration. With the filter disabled or
unavailable the game checks each point in GDScript. The combat grid reuses
the same prepared door list and room transform in either case.

The C++ routine receives world points, prop circles (x, z, radius), door positions
and the three clearance values. It keeps input order, duplicates and exact boundary
points. It keeps no game state. The room script still checks roles, decks, zones,
stairs and sight and decides where people stand. The binding is in NativeBands.
The computation in crowd_clearance.h has no Godot dependency.

For a linked check, run `INDEMMA_NATIVE_CROWD=1 tools/godot_slot.sh ./run.sh --headless --script res://tests/crowd_smoke.gd`.
Check for `Native crowd clearance active: true` and `crowd smoke OK`.
Repeat with `INDEMMA_NATIVE_BANDS=0` to exercise the script path.

## Room tile preparation (PERF.239)

NativeBands reads the existing packed tile and room directories. It returns an
ordered array of tile indices and two packed arrays for the workers. The offsets
describe ground groups in delivery order followed by tree groups in that order.
Each group is a half-open range in the flat row array. The final offset is the row
count. RoomFill holds both arrays while workers run. It releases offsets after
joining the workers and releases rows after preparing floors and dressing.

The script path builds the same groups if the library or either method is absent.
Use `INDEMMA_NATIVE_BANDS=0` to test without the library. Run `room_tiles_smoke`
for family selection, equal-distance ordering, and geometry batch parity.

## Minimap preparation

With native bands enabled the whole-map edge pass runs in the library
(`INDEMMA_NATIVE_BANDS=0` keeps the script path). The loading worker packs the current profile's visible directed exits,
including every target of a multi-target exit. Positions are signed XYZ triples
in source grid order. The four bytes per room follow west, north, east, south.
Open, wall and door use the minimap values 0, 1 and 2. Value 3 prevents incoming
ways from disclosing a secret or a hidden room. Arc pairs hold a source side
index and a target room index. C++ merges reverse edges only across adjacent
cells on the same level. Door takes precedence and an inferred opening can
never create another opening. Missing or rejected batches use script edges.

Discovery changes and redraws keep the live script path. No new map files or
thread pool are required. Compare complete cells, links and extents in
`minimap_source_smoke` and check `native_edges` in the startup minimap timings.
