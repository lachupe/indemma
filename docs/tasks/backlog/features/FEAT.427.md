---
id: "FEAT.427"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
stage: "shots"
branch: "feat/mumecore-godot"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.427 — Rename the core's Godot wrapper: native/mume_core and libmume_core to mumecore_godot, class MumeCore to MumeCoreGodot
## Goal and scope

The user, 2026-11-30: "I dont like double use of the name" (the GDExtension `mume_core`, class `MumeCore`, beside the
core library `mumecore`); chose `mumecore_godot` (ADR 0188). Rename native/mume_core to native/mumecore_godot, the
library to libmumecore_godot (.so, .dll), mume_core.gdextension to mumecore_godot.gdextension (with its .uid), and the
GDScript class MumeCore to MumeCoreGodot: about 12 uses in 9 scripts and 22 files naming mume_core (tools/native_libs.py,
build_native.sh, release/native.sh, the packer's engine list, tests, docs). Old names nowhere afterwards (a check that
forbids them).

## Acceptance

- No `mume_core` or `MumeCore` left outside CHANGELOG.md and dated records; the game starts on the embedded core.

## Validation

Quick gate (link_transports_smoke, pack_loader_smoke, scripts_compile_smoke); tools/release/native.sh for Linux and
Windows; a release start.

## Decisions and evidence

- 2026-11-30, the user: the name mumecore_godot (ADR 0188). Done with FEAT.423 step 3, which changes how the core is
  found.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: with FEAT.423 step 3
Blockers / unverified: none
