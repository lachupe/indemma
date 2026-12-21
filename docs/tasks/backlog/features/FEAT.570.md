---
id: "FEAT.570"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.570 — Symbols kept for every release build
## Goal and scope

Each release keeps, per platform and version, what turns a crash report's addresses into source lines (an unstripped engine
or its symbol file, and the native libraries'), stored beside the release and never shipped; a small tool takes a pasted
report and prints the named frames.

Why: the Mac's three crash reports of 2026-12-08 (FIX.996) named no line: the engine is Godot 4.7.2's stock release template,
stripped, and `tools/release/native.sh` strips the three native libraries.

Two parts of different size:
1. Our native libraries (`libmumecore_godot`, `libband_body`, `libgag_index`): `native.sh` keeps the unstripped file (or a
   split symbol file: dSYM, `.debug`, PDB) and `native_store.py` stores it under the same key. Small.
2. The engine: Godot's stock templates come without symbols, so naming an engine frame needs a template built by us with
   symbols split off (per platform; the macOS one on the CI Mac), and the release then ships OUR stripped template. That
   changes what the release ships and its build time: a decision for the release owner, not a one-session job.

Fact and owner: the release's files, `tools/release/build.sh` and `tools/release/native_store.py`.

From the old-GPU hardening plan (docs/plan/hardening-old-gpus-draft.md, section 10, ticket T7); goal row "Old GPUs" in docs/plan/goals.md; the lowest bar is ADR 0292.

## Acceptance

- The Mac's three reports of 2026-12-08 would have named the trapping line; the tool does so for a crash made on purpose.
- The shipped engine's size is unchanged.

## Validation

A crash made on purpose in a release build on each platform, its report fed to the tool.

## Decisions and evidence

- Decided by Fable, 2026-12-09: not built before the release of 2026-12-09 evening; it changes the release workflow, and that release is the Mac's proof run.
- Part 2 corrects the hardening hand-over's estimate ("Sonnet, 1 session"), which holds for part 1 only.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing; filed from the plan's draft text
Validation: none
Next action: part 1 by the release owner after the release of 2026-12-09; part 2 needs the release owner's design
Blockers / unverified: release owner's call on building our own templates

## Refresh 2026-12-22

Part 1 is due: the release of 2026-12-09 it waited for is long out, and v0.2.1 to v0.3.0 were tagged since without symbols kept.
