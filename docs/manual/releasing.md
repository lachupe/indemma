---
status: current
checked: 2026-12-02
---
# Releasing Indemma: base releases, updates, bug fixes, rollback

How a change on `main` reaches players, written so that someone new can run it. Decisions behind it: ADR 0193 (one
base + one delta), ADR 0207 (signed manifests), ADR 0217 (the `release` branch and `v*` tags), FEAT.424/425/426.
Procedure with checks: skill `indemma-release`. Commands below exist on `main` once FEAT.424 and FEAT.425 have landed.

## The model in one picture

```mermaid
flowchart LR
  main[main: every landing] -->|promote.py: a tested commit| rel[release branch + tag vX.Y.Z]
  rel -->|tag push| ci[GitHub Actions: native libraries, draft release]
  rel -->|desktop, test machine| build[build.sh linux + windows, merge, sign, compress]
  build -->|vX.0.0: publish_base.py| gh[GitHub Releases: the BASE, every pack]
  build -->|vX.Y.Z: delta.py + publish.py| r2[R2 bucket indemma-releases: the ONE delta]
  gh -->|releases/latest/download| launcher[player's launcher]
  r2 -->|releases Worker /delta| launcher
```

- **Base** (a "major" release): every pack, on the game repository's GitHub Releases. Free, unlimited, slow to change.
- **Delta** (a "minor" update or a bug fix): only what changed since the base, on Cloudflare R2, served by the releases
  Worker. Always against the base, never a chain (the user, 2026-11-30: "r2 cloudflare stores only one set of deltas
  vs base image. No chains. Old gone, new uploaded."). Budget 5 GB of the free 10 GB.
- **Versions**: `vMAJOR.MINOR.PATCH`. A new MAJOR is a new base (`v2.0.0`); MINOR is an update, PATCH a bug fix, both
  deltas over the base of their MAJOR (`v1.3.0`, `v1.3.1`).

## Where the launcher finds the files

The manifests do not hold addresses. They name files, versions, sizes, sums and chunks, signed. The addresses are in
`launcher.cfg` beside the launcher, written by `build.sh` from its two settings:

```
[source]
base="https://github.com/lachupe/indemma/releases/latest/download"
delta="https://releases.indemma.workers.dev/delta"
```

So: publishing a new GitHub release (not a draft) moves every launcher to it as the base; replacing the delta on R2
moves every launcher to it. Changing an address means shipping a launcher with a new `launcher.cfg` (the launcher is an
entry of the manifest and updates itself), and keeping the old address alive until players have it.

What protects players: every manifest is signed (`manifest.json.sig`, the key in `keep/release-signing/`, never in a
repository); each carries a `serial` that only grows, and a launcher never installs a serial below the highest it ever
took (rollback protection); a delta made for another base is ignored; a file whose sum does not match is refused.

## Who triggers what

| Step | Who | Where | Command |
|---|---|---|---|
| a fix or feature lands on `main` | the coordinator | test machine | `tools/land_package.sh` (as today) |
| choose the commit and version | the release owner | any | map-tier result of the commit: `tools/gate_results.py` |
| move `release`, tag `vX.Y.Z` | the integrator | test machine | `python3 tools/release/promote.py SHA vX.Y.Z [--allow-reds=..] --apply` |
| native libraries + draft | GitHub Actions | GitHub | starts by itself on the tag (`.github/workflows/release.yml`) |
| build both platforms | the release owner | test machine | `tools/release/build.sh --platform=linux OUT/linux [--previous=BASE/linux]`, same for windows |
| one manifest, signed | the release owner | test machine | `tools/release/merge.py`, `tools/release/sign.py sign` |
| base: attach to the draft | the release owner | test machine | `python3 tools/release/publish_base.py --manifest .. --dir OUT/linux --dir OUT/windows --tag vX.0.0 [--apply]` |
| base: make it public | **the user** | GitHub | publish the draft (it becomes "latest") |
| delta: make it | the release owner | test machine | `python3 tools/release/delta.py --base BASE/manifest.json --new NEW/manifest.json --chunks .. --out DELTA` |
| delta: upload | the release owner, **after the user's go** | test machine | `python3 tools/release/publish.py DELTA [--apply]` (Cloudflare login of the test machine) |

**Same bytes from build to build** (FIX.802): an unchanged file must come out byte-identical, or every update fetches
it again. `native.sh` links and strips without a build time (and refuses a DLL that carries one); the export is
deterministic for one import cache; Godot draws new random node ids each time it imports a model, so the packer judges
a pack by its content without them and, with `--previous`, ships the previous build's file for a pack whose content
did not change. After a change to the release tools, a builder image or Godot, build one platform twice at one commit
(the second with `--previous=` the first) and run `python3 tools/release/same_build.py A B`: it names every entry
(and every file inside a pack) whose bytes differ, exit 1. A deliberate change to `write_pck`'s layout must bump the
packs' `format`, or the next build runs once without `--previous` (else an old file of the same content is shipped).

Every publishing tool is a dry run without `--apply`. Keep each release's build folders (they are the `--previous` of
the next build): `<storage>/releases/<version>/{linux,windows}`.

## The six cases

### 1. First release (v1.0.0, a base)
1. Pick a `main` commit with a recorded map-tier result; name its reds or fix them.
2. `promote.py SHA v1.0.0 --apply`: `release` and the tag go up together; CI builds the native libraries into a draft.
3. `build.sh` for linux and windows (no `--previous`), `merge.py`, `sign.py sign`.
4. `publish_base.py ... --tag v1.0.0 --apply`: packs, chunks, manifest, signature and SHA256SUMS on the draft.
5. Check: install from the draft's files into an empty folder (launcher, local folder source), start the game.
6. The user publishes the draft. Players' launchers now install v1.0.0.

### 2. Update (v1.1.0, a delta)
1. Promote a newer `main` commit: `promote.py SHA v1.1.0 --apply`.
2. `build.sh ... --previous=<storage>/releases/v1.0.0/<platform>` for both platforms, merge, sign: unchanged packs keep
   the base's versions and bytes.
3. `delta.py --base v1.0.0's manifest --new v1.1.0's`: the changed files (or, after the patch-pack slice, only the
   changed entries of each pack) with a signed delta manifest. It refuses a build not made against this base, a
   dropped pack, a delta over 5 GB.
4. `publish.py DELTA --apply`: chunks first, signature, manifest last; the old delta's chunks deleted; read back.
5. Every launcher sees the new delta at its next start and fetches only what it lacks.

### 3. Another update (v1.2.0)
The same as 2, still against v1.0.0 (cumulative). It replaces v1.1.0's delta on R2. A player on v1.0.0 or v1.1.0 gets
v1.2.0 directly. When the delta grows past half of the base (delta.py says so) or near the 5 GB budget: next MAJOR.

### 4. Bug fix (v1.2.1)
The fix lands on `main` like any change, then the same as 2 with a PATCH version. `release` only moves forward from
`main`: whatever else landed on `main` since v1.2.0 ships too. (A fix branch off the tag is not built yet: see
"Gaps".)

### 5. Rollback (a bad v1.2.1)
- **One player**: the launcher's "Go back" returns to what was installed before (`.previous/`).
- **Everyone**: a launcher never goes back to a lower serial, so taking the delta down does not roll anyone back
  (players keep what they have). Instead publish the good content again as a NEW release: rebuild the last good
  commit (`promote.py` refuses an older commit on `release`: see "Gaps"), version v1.2.2, new serial, same base;
  `delta.py` + `publish.py`. Launchers take it as an update.
- **A bad base**: publish a fixed base as the next MAJOR, or a delta over the bad base that repairs it.

### 6. Major release (v2.0.0, a new base)
1. Promote, build WITHOUT `--previous` (or with it: unchanged packs keep their versions, which only helps players).
2. `publish_base.py --tag v2.0.0 --apply`; the user publishes the draft: it becomes "latest".
3. Launchers fetch the v2.0.0 base; the old v1.x delta on R2 names the old base, so it is ignored.
4. Take the old delta down (`publish.py` of v2.0.0's first delta replaces it; or leave it until then).
5. From now on deltas are built against v2.0.0.

## Gaps (to build; each a ticket)
- **Patch packs** (the user, 2026-12-02: "If we changed one file of the huge assets pack, create a delta only
  containing this one file?"): the delta holds only the changed entries of a pack, mounted over it. Under review.
- **One command per case**: today the steps are separate tools; one release script (to write, beside the other tools in tools/release; `base|update`) that runs
  build, merge, sign, compress and the dry runs in order would make a release one command plus the publish step.
- **Rollback to an older commit**: `promote.py` only moves `release` forward; a re-release of an old commit under a new
  version needs a `--rerelease` path (the tag on the old commit's tree, a new serial).
- **Bug fix without what else is on `main`**: a fix branch off a tag is not supported; decide whether it is needed.
- **CI's native libraries are not used by `build.sh` yet**: the desktop builds them again with the same builder
  images. Either `build.sh --native=` reads the draft's files, or the CI job is dropped.
- **macOS**: not built yet (FEAT.426, a probe first).
- **Owed before anything public**: the CC-BY credits file and the GPL source offer (FEAT.418).

## Handing this job to someone
They need: commit access to `lachupe/indemma` and `indemma-libs`; the Cloudflare login on the test machine
(`npx wrangler login`); `gh auth login` with `write:packages`; the signing key file from the user's password storage
copied to `keep/release-signing/manifest-key.pem` (never into a repository); this page and skill `indemma-release`.
