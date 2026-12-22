# 0193 — The store splits into a library and a release store, flagged by code paths; releases are one base plus one delta
Status: superseded by 0457
Date: 2026-11-30   Decided by: the user
Tags: store, release, tooling   Tickets: FEAT.418, FEAT.424

## The user's words
2026-11-30, to the Release build session:
- "the store should be physically split AND flagged. so that things that are not in the release store, do not show up
  while testing."
- "split repos, so that base pack images, binaries, libs, etc are created and stored as products of the github repos."
- Paid or closed licences ("UAL pro, which i bought"): "We probably cannot put it in a public git repo, this one
  should be closed. This pack with closed resources should be stored differently."
- In use: "the game has a code path, which might need this texture, model, music or image."
- Deltas: "r2 cloudflare stores only one set of deltas vs base image. No chains. Old gone, new uploaded."
- A new base: "When we release next big version. Worst case - delta equals pack."
- Compression (zstd per download): "yeah, sounds ok". Pruning: "No, we will curate from time to time."

## Context
Today one private store (mume3d-store) holds everything imported or generated, and a release packs whole store
folders: 3.8 GB, 2.6 GB of it props and texture variants, with no check that anything is used. A release pack is
versioned whole, so adding one model re-downloads a 1.4 GB pack. Nothing is compressed.

## Decision
1. **Two stores, physically apart.**
   - The **library** holds everything imported or generated, with provenance.
   - The **release store** holds only what is in use. A checkout for play and tests pulls the release store only, so
     an unused asset cannot show up while testing.
   - Moving an asset between them is a skill step: import into the library; check out into release; check in.
2. **In use** means that some code path of the game may need the file: reachable from a script, scene, catalogue or
   the baked world, including rare paths (time of day, season, weather, rare mobs). A census tool computes it and
   flags each file. A run-time tour is a cross-check, not the rule.
3. **Open and closed apart.**
   - Assets whose licence forbids redistributing the files (paid or closed packs: EmacEArt, LowWorld, assets bought
     by the user, Freyja's paintings until she agrees) live in a CLOSED store and never in a public repository.
   - Their release form is only the game's own packs, as their licences allow.
   - Open assets (CC0, CC BY, CC BY-SA) can live in a public one.
4. **Products from repositories.** The base packs, binaries and libraries are built from the GitHub repositories (CI,
   FEAT.425) and stored as their products, not built by hand on one machine.
5. **One base plus one delta.**
   - A release is a base (the full pack set, kept on GitHub Releases) plus at most ONE delta against that base
     (Cloudflare R2), cumulative and never a chain.
   - A new delta replaces the old one; the old is deleted.
   - A new base comes with the next big version. Worst case, a delta grows to the size of the pack.
   - Downloads are zstd-compressed; the launcher unpacks and verifies them.
6. **No automatic pruning.** The library keeps everything; the user curates it from time to time.

## Why
A release a player can download: only what the game can use, small updates, nothing shipped by accident against its
licence, and builds anyone with the repositories can repeat.

## Consequences
- R2 cost: storage $0.015 per GB-month, the first 10 GB free; egress is free (Cloudflare's price page, 2026-10-30).
  One base copy plus one delta stays in or near the free tier.
- Needed:
  - the census tool;
  - the store split (library, release and closed) and the skills (import, check, check out and in, install);
  - delta packs and zstd in the packer;
  - the launcher's install and update (FEAT.424);
  - CI building the products (FEAT.425).
  Planned in one ticket, built in steps.
