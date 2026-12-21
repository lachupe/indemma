# 0217 — Releases come from the release branch and v tags; main builds nothing
Status: superseded by 0475
Date: 2026-12-02   Decided by: the user (2026-12-02)
Tags: release, tooling   Tickets: FEAT.425, FEAT.424, FEAT.418

## The user's words
> When will we be able to start github releases? Though I'd like the to split main and release banches in some way.
> Otherwise we will continuously rebuild main daily 200 times

Asked whether a `release` branch moved only to a checked main commit, with `v*` tags as the only thing that builds, fits:
> Do that in parallel
> Create github branches handling, tools, files, configuration to build stuff needed on github, tools to build or upload
> complete baseline packs to github and then tools to build delta files and upload them to the storage. And the storage.

## Decision
1. **main is integration and builds nothing.** Landings go to main as today (tools/land.sh); no workflow runs on a push
   to main.
2. **`release` moves forward only, by one tool.** `tools/release/promote.py SHA vX.Y.Z` fast-forwards `release` to a
   main commit whose map-tier result is recorded (tools/gate_results.py); a commit with reds needs every red named
   (`--allow-reds`), and they are written into the tag's message. Dry run by default; `--apply` (the integrator only)
   pushes branch and tag in one atomic push.
3. **A `v*` tag is the only release trigger.** .github/workflows/release.yml builds on GitHub's runners what needs
   each system (the native libraries, in the builder images kept as private packages by tools/release/push_builders.sh)
   and attaches it to a DRAFT release of the tag. The packs, the engine export and the signed manifest come from the
   desktop (build.sh, publish_base.py: they need the private store and the bake). A draft is published only by the
   user's word.
4. **Between tags, updates are one cumulative delta** on R2 against the last base tag (ADR 0193), built and uploaded
   from the desktop (tools/release/delta.py, publish.py).

## Why
The user's words: main lands up to 200 times a day; a release is a deliberate step from a checked commit.

## Consequences
- FEAT.425's "only v* tags make releases" gets its branch and its tool. CI minutes are spent only on tags (and on a
  manual workflow_dispatch dry run).
- The game repository going public (the user, 2026-12-02: "Make lachupe/indemma public") waits for the user's decision
  on the history scan (<storage>/public-scan/REPORT.md).

## Sources
FEAT.425, FEAT.424, ADR 0193, 0199, 0207; the update service plan (<storage> of the test machine, beside the
repositories: plan-updates-service.md).
