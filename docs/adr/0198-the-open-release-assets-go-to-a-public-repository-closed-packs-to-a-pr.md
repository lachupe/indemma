# 0198 — The open release assets go to a public repository, closed packs to a private one, the library stays private
Status: accepted (a plan; built in the steps below)
Date: 2026-11-30   Decided by: the user ("Plan public repo", to the Laptop Coordinator, after the Release session's proposal
and the Asset reshaping session's costs)
Tags: store, release, tooling   Tickets: FEAT.440, FEAT.424, FEAT.425

## The user's words
2026-11-30, to the Laptop Coordinator: "Plan public repo". On the Arda inputs, to the Asset reshaping session: "We can
in theory just link to their data? And keep a copy in our private repo."  Asked before: whether public and private asset repositories
make sense (the Release session's proposal: indemma-assets public, indemma-closed private, the library private).

## Context
ADR 0196 put the release set in git (`data/release/<pack>.txt`, per file, checked by the gate) and left every file in one
private store, closed packs flagged there (its Q1 and Q2). The game repository goes public with fresh history and new names
(the pre-public audit's runbook: the store is renamed in place and stays private). Outside contributors who clone the public
game need the open release files to run and test it. About 2.5 to 3 GB of the 3.4 GB release is open; GitHub advises
1 to 5 GB a repository and refuses files over 100 MB.

## Decision
1. **Three asset repositories.**
   - The **library** (the renamed store, private): every file, as today. It stays the store tools' source of truth.
   - **indemma-assets** (public): the open part of the release set, every released file whose provenance row allows
     redistribution, at the same paths. Generated models go here only once their service's terms are recorded.
   - **indemma-closed** (private): the released files whose licence forbids redistributing them (`redistribution_allowed:
     false`: EmacEArt, the Kevin Iglesias clips, the Quaternius bestiary; Tripo and Hi3D output until checked). They reach
     players only inside the built packs.
2. **The mechanism of ADR 0196 stays**: the release lists, per file, the gate check, release checkouts, reserve and retire.
   Only where the release files are kept changes: this supersedes the "where" of ADR 0196's Q1 and Q2.
3. **The public repository is written by the store tools only**, from the library and the release set; nobody edits it by
   hand. A contributor's checkout pulls indemma-assets (and indemma-closed when it has access); without the closed files the
   game falls back (each fallback is checked before the switch).
4. **The Arda inputs are linked, not published** (the user): ME-GIS and ME-DEM stay in the private library (`arda/`, as
   today), and a public checkout fetches them from their authors' own downloads (their URLs in `arda/*/SOURCE.txt`).
   **The world pack**, baked from them, is not covered by a link: it stays out of the public repositories until the
   ME-GIS authors agree, and the same question holds for the release packs players download (they carry it).
5. **Order** (FEAT.440): the licence pass; the store tools' extra targets; the size check against GitHub's limits; then
   the switch, timed with the Release session's public release and repository renames.

## Why
Anyone with the public repositories can run and test the game from its open assets, while nothing is shipped against its
licence: the closed files stay private and reach players only inside the packs.

## Consequences
- Every install and every release-set change is pushed to two repositories (public and closed) besides the library; the
  store tools do it in one command.
- The licence pass is a precondition: 1.4 GB of released files have no provenance row (texture tiers, creature bodies),
  and the Meshy and Tripo terms for publishing generations are not yet recorded.
- If indemma-assets grows past GitHub's guidance, its history is restarted at a new base (as releases are, ADR 0193),
  never a growing chain.
- Supersedes ADR 0196's Q1 and Q2 on where the release files and the closed files are kept; ADR 0196 stays for the
  mechanism.

## Sources
FEAT.440; ADR 0193, ADR 0196, ADR 0197; the pre-public audit (`<storage>/tmp/public-audit.md`, its runbook); the Release
session's proposal and the Asset reshaping session's costs, 2026-11-30.
