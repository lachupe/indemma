# 0189 — The Windows release ships no Qt or MinGW runtime DLL; Qt Core is linked into mume_core.dll
Status: superseded by 0474
Date: 2026-11-30   Decided by: the user (ADR 0182's static Qt Core, carried to Windows)
Tags: release, native, tooling   Tickets: FEAT.418

## The user's words
2026-11-29, to the Release build session: static Qt Core for mume_core, "YES" (ADR 0182, which says Windows takes the
same idea with MinGW).

## Context
ADR 0178 said Qt6Core.dll and the compiler runtime ship beside the executable in the engine pack. ADR 0182 then chose
Qt Core linked in statically for Linux, and R5 built Windows the same way.

## Decision
- `tools/release/native.sh --platform=windows` cross-compiles `band_body.dll`, `gag_index.dll` and `mume_core.dll`
  with MinGW-w64 in the image `tools/release/windows/Dockerfile` describes, against a static MinGW Qt 6 Core, and
  links libgcc, libstdc++ and winpthread statically.
- The Windows release ships no Qt6Core.dll, zlib1.dll, libstdc++, libgcc_s or libwinpthread: each DLL imports Windows
  system DLLs only. native.sh checks the imports and refuses a DLL that still imports one of them.
- This replaces ADR 0178's line "Qt6Core.dll and the compiler runtime ship beside the executable"; the rest of 0178
  stands.

## Why
One file per library, as on Linux (ADR 0182): nothing to find or mismatch on the player's system, and a smaller
engine pack.

## Consequences
- The engine pack for Windows holds `mume3d.exe`, the three DLLs and `mume3d.pck` only.
- A new dependency of the core that comes as a DLL must be linked statically, or native.sh refuses the build.
