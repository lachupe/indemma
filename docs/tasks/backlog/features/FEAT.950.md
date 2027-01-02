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
- 2027-01-02, part 1 (release tools) built: `tools/release/patch.py`, the entry field `patch` in delta.py, the format in
  docs/manual/releasing.md ("A pack's unpacking instructions"). Measured v0.6.0 to v0.6.2, each pack rebuilt from the
  v0.6.0 pack (all but the launcher through the delta's own unpacked chunks), zstd as compress.py (level 19, long 27):

| Pack | Entries changed or added | Whole pack today, MB | Instructions raw, MB | Instructions zstd, MB | sha256 equals v0.6.2's |
|---|---|---|---|---|---|
| launcher | 8 of 105 | 1.24 | 0.07 | 0.02 | yes |
| code | 520 of 12759 | 282.11 | 70.10 | 36.12 | yes |
| playdata | 3 of 3 | 0.23 | 1.91 | 0.23 | yes |
| world | 57 of 765 | 518.06 | 524.36 | 499.86 | yes |
| items | 0 of 3136 | 75.53 | 0.34 | 0.12 | yes |
| nature | 0 of 200 | 0.70 | 0.02 | 0.01 | yes |
| props | 140 of 4548 | 769.95 | 97.69 | 57.81 | yes |
| texture_variants | 0 of 4356 | 1315.72 | 0.61 | 0.17 | yes |
| town | 0 of 122 | 33.85 | 0.01 | 0.01 | yes |
| wallkits | 0 of 416 | 61.96 | 0.05 | 0.02 | yes |
| weapons | 0 of 144 | 11.26 | 0.02 | 0.01 | yes |
| all packs | 728 of 26554 | 3070.61 | 695.17 | 594.37 | yes |

  No engine changed, so a player downloads 594 MB instead of 3071 MB (the 0.6.0 base: 4211 to 4232 MB by platform).
  World is 500 MB of it: 57 per-bake files changed (land_place.0.bin 95 MB, cave_shell.bin 70, height_fine.bin 52,
  far_levels.0.bin 43, rooms.var 41, all raw). Items, nature, texture_variants, town, wallkits and weapons only lost
  entries: nothing but their directory travels.
- Fable's three choices kept. Two additions: the rebuild goes by rising offset, because the launcher's pack (written by
  Godot, not by packer.py) lists its directory in another order; an entry has no `patch` when the instructions would not
  be a smaller download. Known limit: an entry back at the base's bytes after an earlier delta changed or dropped it is
  not in that delta's install, so that pack is fetched whole.

## Handoff / resume

Updated: 2027-01-02 CET
Commit: part 1 on feat/delta-files-950 (not pushed)
Implemented: the release tools (patch.py, delta.py, publish.py's checks through the shared chunk list)
Validation: tests.test_release_patch, _delta, _publish, _packer; the two-build measurement above
Next action: part 2, the launcher's rebuild, from releasing.md's format section
Blockers / unverified: no Godot run yet; that today's launcher ignores `patch` is read from ReleaseManifest and LauncherPlan

## Note 2027-01-02

2027-01-02 19:40: branch feat/delta-files-950 @ 4d8311e962 pushed. launcher_chunks_smoke 633 checks passed; install and run smokes passed before the last log-wording commit, not rerun. Waits: quick_gate --landing on the tip (held by the coordinator's Godot freeze for release 0.6.3), then PLEASE LAND; drop commit 98f97b325e at the rebase if fix/launcher-export-2579 landed. Before any publication: a private trial from a 0.6.2 install. Unproved: the disk-full path, release_check.sh on a Mac.
