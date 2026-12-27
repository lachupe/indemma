# 0475 — A release is a checked main commit on a v tag: one base, at most one delta, under MUME's wing
Status: accepted, revised in part by 0572
Date: 2026-12-21   Decided by: the user (source decisions 2026-11-26 to 2026-12-06)
Tags: release, distribution, tooling   Tickets: FEAT.418, FEAT.424, FEAT.425, FEAT.426

Note: Accepted (merges six accepted decisions, two in part; no new rule).

## Evidence
- 2026-11-26: "I'd better stay under the wing of mume atm and have an entry on their page if even at all." (0199)
- 2026-11-30: "r2 cloudflare stores only one set of deltas vs base image. No chains. Old gone, new uploaded."; a new base:
  "When we release next big version. Worst case - delta equals pack." (0193)
- 2026-12-02: "I'd like the to split main and release banches in some way. Otherwise we will continuously rebuild main daily
  200 times" (0217)
- 2026-12-06: "Build tools for quick fixes release. Do a release without the test. Then run the test" (0282); "We need all
  3 platforms" (0283)

## Decision
**Branch and tag** (from 0217)
1. `main` is integration and builds nothing: no workflow runs on a push to it.
2. `release` moves forward only, by one tool: `tools/release/promote.py SHA vX.Y.Z` fast-forwards it to a main commit whose
   map-tier result is recorded (`tools/gate_results.py`). A commit with reds needs every red named (`--allow-reds`), and they
   go into the tag's message. It is a dry run unless `--apply`; the integrator alone pushes, branch and tag in one atomic push.
3. **Quick fix.** `--untested` promotes a main commit without a map-tier result; every other rule holds. The tag's message says
   the tier was not run. It is run on the commit afterwards and what it finds is fixed forward in the next update. The
   release owner names such a release as a quick fix to the user. (from 0282)
4. A `v*` tag is the only release trigger (a manual workflow run is a dry run). `.github/workflows/release.yml` builds what needs each
   system (the native libraries, in builder images kept as private packages by `push_builders.sh`) and attaches it to a draft release of
   the tag. The packs, the engines and the signed manifest come from the machine that holds the store and the bake (`build.sh`,
   `publish_base.py`).
5. A draft release is published only by the user's word. An upload of an update waits for the user's go. (from 0217, 0282)

**Base and delta** (from 0193)
6. A release is a base (the full pack set, kept on GitHub Releases) plus at most ONE delta against that base (Cloudflare
   R2), cumulative, never a chain. A new delta replaces the old one, which is deleted. At worst a delta grows to the size of
   the packs. Downloads are zstd-compressed; the launcher unpacks and verifies them.
7. From 1.0 a new base is a new MAJOR. Before 1.0 a release that adds a platform is a new base under its own version, without a
   new MAJOR, because a delta cannot bring an engine for a platform its base lacks. (from 0283)
8. Between tags the updates are that one delta against the last base tag, built and uploaded from the desktop
   (`delta.py`, `publish.py`). `update.sh` builds, signs and makes a delta in one command, ending in the upload's dry
   run. (from 0217, 0282)

**Audience**
9. No store listing (Steam or similar). The game is offered under MUME's wing: at most an entry on MUME's own pages and private
   links to friends and testers. MUME's permission for its own texts is asked as part of going public. (from 0199, 0178)
10. Updates come from the project's own R2, beside the requests Worker: static files, a manifest, the packs. The base comes
    from the game repository's GitHub Releases. (from 0199)
11. A public release first needs the licence check of every shipped pack (paid packs such as emaceart and Kevin Iglesias,
    Meshy and Tripo models) and the GPL source offer. (from 0178)

## Why
Main lands up to 200 times a day; a release is a deliberate step from a checked commit, and small fixes reach players the
same day. A visible store listing is the risk for a fan client of a tolerated fan game.

## Consequences
- What a changed pack looks like inside a delta: [0221](0221-a-delta-carries-each-changed-pack-as-unpacking-instructions-the-launch.md).
- The zone music's licence goes back to the user before any release beyond alpha testing:
  [0274](0274-the-zone-music-ships-under-cc-by-sa-4-0-in-the-base-release-while-alph.md).
- The game repository `lachupe/indemma` is public (the user, 2026-12-23: "lachupe/indemma is public").
- What a release holds and how it is built: ADR 0474, ADR 0457.

## Replaces
- 0178: only its audience and licence lines (9, 11); the rest is in ADR 0474.
- 0193: points 4 and 5 (4, 6). Point 4's "base packs ... built from the GitHub repositories (CI) ... not by hand on one machine"
  is carried as 0217 left it: CI builds the native libraries, the packs come from the desktop. Dropped: the R2 price
  note of 2026-10-30. Points 1, 2, 3 and 6 are in ADR 0457.
- 0199: all carried (9, 10).
- 0217: all carried (1, 2, 4, 5, 8, Consequences).
- 0282: carried in 3, 5, 8. Dropped: `update.sh` "merges" (merge.py was deleted by 0284).
- 0283: carried in 7. Dropped: v0.1.0 as a base and its delta size (done).

## Sources
ADRs 0178, 0193, 0199, 0217, 0282, 0283; `tools/release/`; docs/manual/releasing.md.
