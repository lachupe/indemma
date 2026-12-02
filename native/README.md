# Fast rooms

"Fast rooms" puts three things behind one switch:
- the C++ band body (below);
- two plan workers;
- the room data cache (RoomDataCache, MapLayout.data_cache).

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
  `fast rooms on: band bodies C++, plan workers 2, room data cache on`.
- Each part keeps its own switch, and an explicit one wins over the bundle, on or off:
  - `--native-bands` / `INDEMMA_NATIVE_BANDS=0|1`;
  - `--plan-workers=N` / `INDEMMA_PLAN_WORKERS=N`;
  - `--room-data-cache` / `INDEMMA_ROOM_DATA_CACHE=0|1`.

## Where the library does not load

- No `.so`, another OS or CPU (only Linux x86_64 is built), or a web export: the bands' bodies stay GDScript's, which
  are the same bit for bit. Nothing warns; the start line says why, for example
  `band bodies GDScript (res://native/band_body.gdextension is missing)`. The workers and the cache still apply.
- The Web export preset leaves `native/` out (export_presets.cfg), and BandBodies does not try to load it on the web.
- `INDEMMA_NATIVE_LIBRARY=res://...` loads another `.gdextension` instead; a path that is not there is the missing
  library. `tests/native_fallback_smoke.gd` (fast tier) uses it.

## In the tests

- Every test runs with fast rooms on, as the game does; `INDEMMA_FAST_ROOMS=0` in the environment of a test run
  switches it off there too.
- A test that needs GDScript's path calls `fast_rooms_off()` (tests/test_support.gd) first: the serial tests whose time
  budgets were set without it (combat_timing, creature_entrances, instance_cache, instance_surround, local_spaces).
  `native_bands_smoke` compares both bodies itself, and `room_data_cache_smoke` switches the cache off to set it by hand.

## What to compare in a window

Compare `--no-fast-rooms` against the default on the same route, with the power cable in:
- the "Built the land" ms per room;
- how it feels: hitches while walking and filling after a relocation;
- the bands must look the same: hedges, rock banks, cliffs, fences and bank mounds, in the same places.

The bodies are identical bit for bit in the tests, so any visible difference is a bug.

# The Gag matcher (FEAT.34)

`NativeGagIndex` (`native/gags/`, `native/bin/libgag_index.so`, loaded by `native/gag_index.gdextension`) matches the
Log's lines against the Gag list (docs/adr/0001-gags-in-a-client-engine.md). Its surface is `add_rule(id, regex)`,
`remove_rule(id)`, `match_line(line)` (the smallest matching id, or -1), `clear()`, `rule_count()`, and the static
`analyse(regex)` the tests compare.

- GDScript's `GagIndex` (src/runtime/session/gags/gag_index.gd) is its reference, line for line; `tests/gag_engine_smoke.gd`
  holds the two to the same answers on 5000 rules and a captured session (tests/fixtures/gags/, tools/gag_fixture.py)
  and prints the time per line.
- `GagList` loads it on first use (GDExtensionManager); where it does not load (no `.so`, another OS, the web export)
  or `INDEMMA_NATIVE_GAGS=0` says off, the list uses `GagIndex`. The game's start log says which:
  `gags: 12 rules, native engine`.
- Build: `tools/build_native.sh --only=gag_index` (or with no `--only`, both libraries); its build folder is
  `native/build-gags/`. The `.so` is not in git; rebuild (`tools/native_libs.py` does it when needed) after changing
  `native/gags/src/`.

# The MMapper core (ADRs 0170 and 0188)

`MumeCoreGodot` (`native/mumecore_godot/`, `native/bin/libmumecore_godot.so`, loaded by `native/mumecore_godot.gdextension`)
is MMapper's core library inside the game: telnet, GMCP, MCCP, MUME's XML and the `MMapper.*` packages, with no I/O of its own. It is a Node
with thin bindings of indemma-libs' `mumecore/src/core/MumeCore.h` (`mumecore/CORE-BACKEND.md` there): `connected()`, `disconnected()`,
`connection_failed(reason)`, `feed_from_mud(PackedByteArray)`, `take_to_mud() -> PackedByteArray`, `take_close_request()`,
`send_from_frontend(name, json)`, `type_line(line)`, `take_packages()` (an Array of `[name, json]`: the WebSocket frame
`name + " " + json`, the JSON left as text for the caller to parse as MumeLink does), `take_log()`, `tick(ms)`,
`next_timer_due_ms()` (-1 for none), `is_core()`. `CoreTransport` (src/runtime/session/core_transport.gd), the game link's
embedded transport, owns one with a StreamPeerTCP/StreamPeerTLS to MUME; `./run_core.sh` (or `./run.sh -- --link=embedded`)
starts the game on it (docs/current/session-and-protocol.md, "Two transports").

- **One thread, one core.** The core is made on the node's first call, and every call must come from that thread (the main
  thread, `_process`); nothing blocks or calls back. One per process: a second node pushes an error and answers nothing.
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

# Native bands (an experiment, branch native-bands)

This is RoomBands.band_body() and SideKindBands in C++, with the ground they read
(TerrainFacts.ground_height(), drawn_height()). It is a GDExtension, `NativeBands`, ported line for line.
GDScript stays the fallback; it is on by default with fast rooms (above).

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

- `--native-bands` or `INDEMMA_NATIVE_BANDS=1`: the C++ body.
- `--plan-workers=N` or `INDEMMA_PLAN_WORKERS=N` (1 to 3, default 1): the number of RoomPlans batches with the pool at once.
- Check that it loaded: the start log prints
  `native bands: band_body 1 (RoomBands.band_body() and SideKindBands of 2026-10-09)`.
  If the library does not load, one warning `native bands: ... the bands' bodies stay GDScript's` is printed and the game
  goes on with GDScript.

## What to compare in a window

- Compare the "Built the land" ms per room on the same route, with the cable in:
  - plain;
  - against `--native-bands --plan-workers=2`.
- The bodies themselves are about 50 times faster: 19 bands/s in GDScript against 970 bands/s on one C++ worker and
  about 1,800 on two (tools/band_body_probe.gd --mode=throughput).
- One window run with C++ on 2 workers took 105-170 ms a room, against 89 ms plain, on battery. Those fill frames were main-thread work. This is not measured headless yet.

## Checks

- `tests/native_bands_smoke.gd` (no map) compares the C++ code with GDScript: the random draws, the ground and 60 bodies.
- `tools/band_body_probe.gd --mode=compare` does the same over the map's own bands. 2,656 bands were identical, with 55,132
  transforms bit for bit.

# Tracy (developer build)

`native/tracy/` is `MumeTracy`, Tracy's client for the zones of `Prof` (src/shared/core/prof.gd). It is built only by
`tools/build_tracy.sh` (into native/tracy/bin/, beside its own .gdignore so the editor never lists it) and loaded only
with `INDEMMA_TRACY=1`; `tools/build_native.sh`, `tools/native_libs.py` and the export know nothing of it. How to capture
and view: docs/manual/profiling.md.

# The client language's reader (FEAT.457, ADR 0214)

`TtLanguage` (`native/mumecore_godot/src/tt_language.cpp`, in `libmumecore_godot.so`) binds indemma-libs mumeproto's tt++
reader (`TtScript.h`, `TtKeys.h`) for GDScript: static `read(text)` -> `{rules, classes, diagnostics}` (Dictionaries; a
text pattern carries its PCRE2 `regex` for Godot's RegEx and the `group_args` each group fills), `normalize_key(name)`
(webcockpit's key name, "" for a click or an unknown key) and `check_verb(name)` ("" where an Indemma verb may take the
name, else why not). Stateless; any thread. It needs an indemma-libs checkout with the reader (mumeproto `Tt*`).
`tests/tt_language_smoke.gd` (fast) calls it through `ClassDB.class_call_static` and skips where the class is missing.

# The ICMP probe (FEAT.466)

`IcmpProbe` (`native/mumecore_godot/src/icmp_probe.h`, in `libmumecore_godot.so` / `mumecore_godot.dll`) measures the link to
MUME's packet loss for `LinkQuality` (src/runtime/session/link_quality.gd): `start(host, interval_ms)`, `stop()`,
`take_results()` (`{rtt_ms}` or `{lost: true}`), `state()` (`ok`, `not_allowed`, `unresolved`), `refuse_for_test(on)`.
A worker thread sends one echo per interval and waits up to 2 s for it; no program runs and no third-party library is
used (`icmp_echo.cpp`):

- Linux and macOS: an ICMP datagram socket (`SOCK_DGRAM`, `IPPROTO_ICMP`, unprivileged). Linux allows it to the groups in
  `net.ipv4.ping_group_range` (systemd distributions open it to all); outside them the socket is refused (EACCES/EPERM)
  and the state is `not_allowed`: the mark shows no loss and the tooltip says "loss n/a: this system does not allow
  ping". Never an error.
- Windows: `IcmpSendEcho2`/`Icmp6SendEcho2` (iphlpapi; the CMake links iphlpapi and ws2_32 for WIN32) with an event, waited
  in slices; `stop()` waits out an echo already sent (at most 2 s).
- Checks: `tests/icmp_probe_smoke.gd` (127.0.0.1, a forced refusal, a host with no address; skipped without the library).
  `tests/link_quality_smoke.gd` uses a fake with the same methods. The probe is made only for a real link (not
  `OfflineLink`), so tests and tools send no echo.
