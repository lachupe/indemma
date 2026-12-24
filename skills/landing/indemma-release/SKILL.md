---
name: indemma-release
disable-model-invocation: true
description: >-
  Ship Indemma to players: choose the main commit, promote it to the release branch with a v tag, build both platforms,
  sign, then publish a base release on GitHub (a major, vX.0.0) or a delta on R2 (an update or bug fix, vX.Y.Z), check
  it, and roll back by re-releasing. Use for "make a release", "ship an update", "publish a bug fix", "new base",
  "major release", "roll back the release", "what is released", "delta", "promote", or when handing the release job to
  someone new.
---

# Release

Runs: this session, on the test machine (the build, the signing key and the Cloudflare login are there).

The model, the six cases (first release, update, another update, bug fix, rollback, major) and every command:
[docs/manual/releasing.md](../../../docs/manual/releasing.md). Decisions: ADR 0193, 0207, 0217.

1. **Which case.** New MAJOR (a new base on GitHub Releases) when the delta would pass half the base or the 5 GB
   budget, a pack is dropped, or the user calls a major; otherwise a delta (MINOR for an update, PATCH for a fix).
   Read the current base and delta: the newest GitHub release (`gh release list --repo lachupe/indemma`) and the
   delta manifests (`curl -s https://releases.indemma.workers.dev/delta/manifest-<platform>.json` for `linux.x86_64`,
   `windows.x86_64`, `macos.universal`, and `manifest.json`, the one launchers from before ADR 0537 read). A platform
   that cannot be built does not hold the others: a partial delta (`--platforms=linux,windows`, ADR 0537); the base is
   never split.
2. **The commit.** A `main` commit with a recorded map-tier result (`tools/gate_results.py`); its reds named or fixed.
   Ask the user before any release that players will get: the version, what is in it, the reds.
3. **Promote** (the integrator only): `python3 tools/release/promote.py SHA vX.Y.Z [--allow-reds=..]` dry run, then
   `--apply`. The tag starts the GitHub workflow (native libraries into a draft). A quick-fix release with no map-tier
   run: `--untested` (the tag says so; run the map tier on the commit afterwards).
4. **Notes first**: `data/release-notes/X.Y.Z.md` is written for players and `python3 tools/release/notes.py check X.Y.Z`
   passes (`draft` makes the skeleton; manual, "The release notes"); build.sh refuses the release without it.
   **Build** every platform on the test machine in one run, between landing packages (one export Godot; check
   `tools/godot_slot.sh --package-status`): `tools/release/build.sh <storage>/releases/vX.Y.Z --release=X.Y.Z`, with
   `--previous=<storage>/releases/<base>` for a delta: one export, the packs once, an engine per platform, one signed
   manifest. Keep the folder: it is the next release's `--previous`. For an update, this and the delta in one:
   `tools/release/update.sh vX.Y.Z --base=<base> [--from=<checkout at the tag>]`, ending in publish.py's dry run.
5. **Publish**, dry run first, the `--apply` only after the user's go:
   - base: `publish_base.py --manifest OUT/packs/manifest.json --dir OUT --tag vX.0.0 --apply`; the USER publishes the draft;
   - delta: `delta.py --base .. --new .. --chunks .. --out .. [--platforms=..] [--refresh-held=..|base]`, then
     `publish.py DELTA --apply`. publish.py refuses a partial release while the published `manifest.json` predates
     ADR 0537: add the launcher refresh (manual, "A release for some platforms").
6. **Check** as a player: a launcher from the previous release in an empty or old install folder updates to the new
   one (Linux; Windows under Wine off-screen); the game starts. Say what was published, where, and its version.
7. **Rollback**: never take the delta down to roll back (launchers keep the higher serial). Re-release the last good
   content as a new version (case 5 of the manual). One player: the launcher's Go back.
8. **Never**: a signing key in a repository, log or message; `--apply` without the user's go; a release from a branch
   other than `release`; a delta built without `--previous` of its base.
