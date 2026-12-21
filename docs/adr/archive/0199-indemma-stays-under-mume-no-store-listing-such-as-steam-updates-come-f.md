# 0199 — Indemma stays under MUME: no store listing such as Steam; updates come from our own R2
Status: superseded by 0475
Date: 2026-11-26   Decided by: the user
Tags: release, distribution   Tickets: FEAT.418, FEAT.424

## The user's words
> I'd better stay under the wing of mume atm and have an entry on their page if even at all. R2 worker sounds like a good first alternative for deploying updates.

## Context
Asked on 2026-11-26 (the desktop session) how a release reaches players. The rights around Middle-earth are split: the
Tolkien Estate holds the texts, Middle-earth Enterprises the game rights; MUME itself is a long-tolerated free fan game.
A store listing would make the client far more visible than MUME is.

## Decision
- No store listing (Steam or similar). The client is offered under MUME's wing: at most an entry on MUME's own pages, and
  the friends-and-testers links of ADR 0178.
- Updates come from the project's own Cloudflare R2, beside the requests Worker (`services/requests-worker`): static
  files, a manifest, the game's packs (ADR 0177, 0193).
- The user expects MUME's permission for its own texts to be obtainable; asking for it is part of going public.

## Why
A visible store listing is the risk for a fan client of a tolerated fan game; staying with MUME keeps it among MUME's
players.

## Consequences
- The launcher and updater (FEAT.424) download the delta from R2 and the base release from the game repository's own
  GitHub Releases (the user, 2026-11-30, recorded in FEAT.424 and FEAT.425; ADR 0207); ADR 0193's one base plus one
  delta fits this.

## Sources
The desktop session's notes, 2026-11-26; FEAT.418; FEAT.424; ADR 0177, 0178, 0192, 0193.
