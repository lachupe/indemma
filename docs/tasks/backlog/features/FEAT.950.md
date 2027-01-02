---
id: "FEAT.950"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Quick fixes"
verification: {"test": "Every changed pack rebuilds byte-identical from v0.6.0 and the launcher smoke installs it"}
topic_plan: "self"
fast_check: "tests/test_release_patch.py"
deep_check: "launcher_install_smoke plus the v0.6.0 to v0.6.2 two-build rebuild"
implementers: ["18724b17-8a17-5a3b-a9b6-d1a3fe8e3ca4", "Quick fixes"]
stage: "in-progress"
branch: "feat/delta-files-950"
worktree: "mume3d-feat950"
assignment: {"session": "18724b17-8a17-5a3b-a9b6-d1a3fe8e3ca4", "name": "Quick fixes", "machine": "archalpha", "worktree": "mume3d-feat950", "branch": "feat/delta-files-950", "started": "2027-01-02T16:37:59Z"}
---

# FEAT.950 — Deltas carry only the changed files of a pack; the launcher rebuilds the pack (ADR 0221, never built)
## Goal and scope

Request: the user, 2027-01-02: "Speed up quick fixes, at least for linux and windows machines. How can we do that?";
told that deltas still carry whole packs: "But we had deltas, as file level update already!"; then: "Build it".
The decision is ADR 0221 (2026-12-02): "If we changed one file of the huge assets pack, create a delta only containing
this one file?"
Outcome: a delta carries, for each pack that changed since the base, the new pack's directory and only the bytes of the
entries a base install lacks; the launcher writes the new pack in `.update/` from the installed pack plus the download
and checks the whole file's sha256. Not in scope: the build's speed (the Mobile export, compression level), a fix
branch off a release tag (ADR 0221 keeps fixes on `main`), macOS-only work.
Depends on: none
Constraints: ADR 0221 (rebuild, never edit in place, never mount patch packs; cumulative against the base, matched by
content; an entry found nowhere falls back to a whole pack), ADR 0193 (one base, one delta, no chain), ADR 0207 and
0468 (signed manifests, only signed releases, staging in `.update/`, Go back), ADR 0537 and 0572 (a manifest per
platform, on GitHub, assets under 2 GiB), FIX.802 (same bytes from build to build).

Fact and owner: none (release tooling and the launcher's installer; no bake or game fact)

## Acceptance

- Measured on the kept builds v0.6.0 and v0.6.2 (`<storage>/releases`): for every pack that differs, the tool's
  instructions applied to the v0.6.0 pack give a file byte-identical to v0.6.2's, and the ticket records each pack's
  download size before and after (today: code 282 MB, world 518 MB, props 770 MB, texture_variants 1316 MB).
- A launcher with the rebuild, installed at the base or at any earlier delta, updates by fetching only the
  instructions, and the installed pack's sha256 equals the manifest's.
- A damaged or foreign installed pack (an entry found nowhere, or a wrong sum after the rebuild) ends in a whole,
  correct pack, never in a broken install; an interrupted rebuild resumes or restarts cleanly; Go back still works.
- A launcher from before this change, reading the same delta, still updates as today (whole packs) and takes the new
  launcher with it.
- The free-space count covers the pack being written while the old one still stands.
- delta.py's refusal when a delta passes half the base counts what is really downloaded.

## Validation

tests/test_release_delta.py, tests/test_release_packer.py, a new tests/test_release_patch.py (make and apply, byte
identity, removed and added entries, a damaged source), tests/launcher_install_smoke.gd and
tests/launcher_chunks_smoke.gd extended for the rebuild and its fallbacks; the two-build measurement above run once
on the test machine (Python only). Before any publication: one real install taken from 0.6.2 to a trial delta served
privately (releasing.md, "A private test release").

## Decisions and evidence

- 2027-01-02, measured: the 0.6.2 delta over 0.6.0 is 2.9 GB of whole packs; in the code pack 520 of 12,759 entries
  differ (69 MB of 710 MB raw). `tools/release/patch.py` of ADR 0221 exists on no branch; FEAT.424 closed on slice 4
  (zstd chunks of whole files).
- Fable's choices, reversible, for the builder to confirm or replace with a reason:
  1. Old launchers: the delta entry keeps its whole-file `chunks` and gains the instructions beside them, so a launcher
     that does not know the new field updates as today. Whole chunks can leave the delta after the next base ships the
     rebuilding launcher; then the fallback is the base's pack from the base address plus the instructions.
  2. Matching uses the md5 the pack's directory already holds per entry (path, size, md5); the installed pack is not
     hashed entry by entry, the whole-file sha256 at the end is the proof.
  3. The instructions travel as one file per pack, cut and compressed like any other file (compress.py's chunks).

## Handoff / resume

Updated: 2027-01-02 CET
Commit: none yet
Implemented: nothing
Validation: none
Next action: build on feat/delta-files-950
Blockers / unverified: none
