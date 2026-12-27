# 0572 — Releases and every delta come from GitHub; a new base moves installed launchers over
Status: accepted
Date: 2026-12-27   Decided by: the user (the goal); the mechanism by the FEAT.835 session, for review
Tags: release, launcher, distribution, tooling   Tickets: FEAT.835, FIX.2106

## Evidence
- 2026-12-27, the user, on whether the next release can switch to GitHub fully: "yes, use github fully for release and
  future deltas".

## Context
Cloudflare has AAAA records and GitHub has none, so a player whose IPv6 is broken reached the base and not the delta
(FIX.2106). The delta published on 2026-12-27 (0.4.3 over 0.3.0) was 3.96 GB, more than the base. `launcher.cfg` of
every installed launcher names the delta on the releases Worker, and no manifest may rewrite that file.

## Decision
1. **The base** stays on the game repository's GitHub Releases, read from `releases/latest/download`.
2. **The delta** is the assets of one pre-release tagged `delta` on the same repository, never "latest", read from
   `releases/download/delta`. `tools/release/publish.py` writes it: chunks first, then each platform's signature and
   manifest, then it deletes what no published manifest names. One base and at most one delta per platform, never a
   chain, as before.
3. **Only per-platform manifests.** The delta holds `manifest-<platform>.json` and its `.sig`. The shared
   `manifest.json` and the launcher refresh of ADR 0537 points 3 and 4 are gone: no launcher from before ADR 0537 reads
   GitHub's delta.
4. **The switch is a new base.** The first release after this one is a base, for every platform, not a delta. An
   installed launcher reads it from GitHub as always; the delta it still reads on the releases Worker is for the old
   base and is ignored. It installs the new base with its new launcher.
5. **The old address moves in the launcher.** A `delta=` on a `workers.dev` host beside a base on
   `releases/latest/download` is read as that repository's `delta` release. `launcher.cfg` is not rewritten.
6. **The releases Worker and the R2 bucket are left as they are.** Nothing publishes to them any more. A launcher from
   before the switch ignores the delta they serve, but it must still be able to read the address: an answer of 404 is
   enough, while a host that stops resolving, times out or answers 5xx stops its updates, the switching base included.
   Taking the delta down is a separate step on the user's word and leaves the address answering.
7. The 5 GB budget of the delta is gone (it was R2's free tier). GitHub's limits apply: 1000 assets a release, under
   2 GiB each. `delta.py` still says when a delta passes half the base.

## Why
One host for everything the launcher reads, with no quota and no Cloudflare login to publish. A new base needs no
deploy and no bridge, and costs players no more than the delta it replaces.

## Consequences
- Revises ADR 0475 points 6, 8 and 10 in part (the delta's place) and ADR 0537 points 1, 3, 4, 7 and 8 in part.
  ADR 0221 is unchanged: what a delta holds does not depend on where it lies.
- A player whose launcher cannot reach Cloudflare and who has a whole install does not take the new base by itself: that
  launcher stops the update when the delta cannot be read. They download the new launcher from the GitHub release once.
  The release notes of the switching base say so.
- Until the switching base is published, no update can go out: the R2 publisher is removed.
- A replaced signature or manifest is uploaded beside the old one under another name and then renamed, so a broken
  upload leaves the published pair whole. A check in the second or so between the renames can find a missing or
  mismatched signature and refuses the delta until the next check.
- A player who uses "Go back" on the switching base before starting the game returns to a launcher that reads the old
  address and holds back that base: it takes nothing until a newer base. The release notes say not to.
- Finds and map-edit uploads stay on Cloudflare.

## Alternatives considered
The releases Worker redirecting to GitHub (needs a deploy and keeps Cloudflare in the path that broken IPv6 cannot
reach); delta assets on the base release itself (both have a `manifest.json`, and a published release would be written
to); one release per delta found through GitHub's API (rate limited).

## Sources
FEAT.835, FIX.2106; `tools/release/publish.py`, `tools/release/delta.py`, `src/runtime/launcher/launcher_config.gd`;
docs/manual/releasing.md.
