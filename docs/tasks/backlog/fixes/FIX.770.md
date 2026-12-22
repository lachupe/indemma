---
id: "FIX.770"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "9c8a5ee23 2026-12-01"
closed: "2026-12-12"
---

# FIX.770 — indemma-libs Debug build does not link: _GLIBCXX_DEBUG only in mumecore, not mumetext/mumesync
## Goal and scope

A Debug build of indemma-libs on its own (`cmake -DCMAKE_BUILD_TYPE=Debug`) does not link: mumecore's CMakeLists (MMapper's)
adds `-D_GLIBCXX_DEBUG` in Debug, mumetext and mumesync do not, so their `std::vector` and the like are different types
(`std::__debug::vector`) and the symbols do not match. Found by UI Fixes building the login memory fix (indemma-libs
fix/login-memory-prompt 3ac2d64), reported by the Coordinator 2026-12-01. From MMapper the flag is set by MMapper's own
`add_definitions()` before `add_subdirectory(external/indemma-libs)`, so the GUI build is not affected.

Fix (indemma-libs, top-level CMakeLists.txt): standalone (`PROJECT_IS_TOP_LEVEL`), not MSVC, build type Debug as mumecore
decides it: `add_compile_definitions(_GLIBCXX_DEBUG)` before any library is added, so every library uses the same
standard library.

## Acceptance

- `cmake -S . -B build-debug -DCMAKE_BUILD_TYPE=Debug && cmake --build build-debug && ctest --test-dir build-debug` passes
  in indemma-libs.
- Release and RelWithDebInfo builds unchanged; the GUI MMapper build unchanged.

## Validation

The Debug build and ctest above on arch; the usual RelWithDebInfo ctest.

## Decisions and evidence

- The Coordinator, 2026-12-01: "a Debug build of indemma-libs doesn't link. mumecore adds -D_GLIBCXX_DEBUG in Debug and
  mumetext doesn't, so the std::__debug::vector symbols mismatch." File as a FIX.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: indemma-libs fix/debug-glibcxx-all cc92103dff64769f54796bab071c8c44fb26ae7d (main fast-forwards to it)
Implemented: the top-level definition
Validation: arch: standalone Debug build links, ctest 28/28 passed (2026-12-01)
Next action: land (libs main fast-forwards)
Blockers / unverified: none

## Try this (the user)

Landed (see `landed:`); recorded 2026-12-02 by the Release build session from the branches on main.

- Nothing in the game: the indemma-libs Debug build links (developers).

## Closed 2026-12-11 (Track C triage)

Landed per the record (landed: 9c8a5ee23, indemma-libs Debug build links, ctest 28/28 recorded 2026-12-01); a developer-only change, no player-visible effect (ADR 0222). Not re-run here: the libs live in the sibling repository.
