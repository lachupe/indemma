# 0182 — Release native libraries are built in an Ubuntu 22.04 container, with Qt Core linked in statically
Status: superseded by 0474
Date: 2026-11-30   Decided by: the user via the coordinator
Tags: release, native, tooling   Tickets: FEAT.418

## The user's words
2026-11-29, to the Release build session: static Qt Core for mume_core, "YES"; "lets build using older ubuntu docker
container or so".

## Context
`libmume_core.so` as `tools/build_native.sh` builds it links the system's shared Qt 6 Core, and through it ICU (about
39 MB), glib, pcre2, systemd and more, at the versions of the machine that built it. A library built on arch also asks
for arch's glibc, which older systems do not have. MMapper's core uses Qt Core only (no GUI, no network, no D-Bus).

## Decision
- The release's Linux native libraries (`band_body`, `gag_index`, `mume_core`) are built by `tools/release/native.sh`
  in the image `tools/release/linux/Dockerfile` describes: Ubuntu 22.04, gcc 12, godot-cpp 10.0.0-stable, and Qt 6
  Core built from source as static libraries without GUI, widgets, ICU, glib, D-Bus, OpenGL or OpenSSL.
- `libmume_core.so` carries its Qt inside; all three link libstdc++ and libgcc statically. The release ships no Qt
  file. A player needs glibc 2.35 or newer (Ubuntu 22.04, Debian 12, Fedora 36 and later).
- A checkout keeps the host's libraries (`native/bin`, `tools/build_native.sh`); only a release uses the container's.
- Windows (R5) takes the same static Qt Core idea with MinGW.

## Why
One file per library with nothing to find on the player's system, and an old enough C library that friends on other
distributions can start it. Without ICU, Qt Core's text functions fall back to its own (no locale-aware collation);
the core does not use them. D-Bus is not needed by the core: saved passwords and other desktop services, if ever
wanted, belong to the game, not to MMapper's core.

## Consequences
- The first `tools/release/native.sh` builds the image once (it compiles Qt Core: tens of minutes).
- native.sh refuses a library that still names a shared Qt or libstdc++, and prints each library's newest glibc symbol.
- Changing the Qt version is a Dockerfile `QT_VERSION` change and a new image tag in native.sh.

## Sources
FEAT.418; docs/current/plan-release-build-2026-11.md; ADR 0170 (the core in the game), ADR 0178 (Linux and Windows
first).
