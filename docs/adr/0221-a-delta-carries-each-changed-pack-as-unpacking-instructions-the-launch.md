# 0221 — A delta carries each changed pack as unpacking instructions; the launcher rebuilds the pack
Status: accepted
Date: 2026-12-02   Decided by: the user
Tags: release, launcher   Tickets: FEAT.424, FIX.802

## The user's words
> On the other hand, we can do something like "unpacking instruction"?
> If we changed one file of the huge assets pack, create a delta only containing this one file?

> Let fable review this idea

Asked to choose between the launcher rebuilding the pack (recommended) and mounting patch packs over it:
> Yes. What would the istructions looks like? Sort of installation package? How can godot edit existing pack files?

On bug fixes shipping with the rest of main:
> Sure, ship

## Context
A delta (ADR 0193) holds whole files: one changed model put the whole props pack (hundreds of MB) into it. A Fable
review (<storage>/release-delta/fable-patch-packs.md) compared two real Windows builds entry by entry: of 22,335
entries in 17 packs, 14 packs did not differ at all, the code pack in 4 entries, murals in 37 (0.14 MB), emaceart in 1
(2.1 MB); rebuilding three packs from the older pack plus only the differing entries with packer.write_pck gave files
byte-identical to the newer build's.

## Decision
- For each pack that changed since the base, the delta carries its unpacking instructions: the new pack's header and
  directory (every entry's path, size, md5), the bytes of the entries a base install does not have, and the whole new
  pack's sha256 in the signed manifest.
- The launcher never edits a pack in place. In its staging folder (`.update/`) it writes the new pack file from the
  start: each entry's bytes copied from the installed pack (found by path, size and md5) or taken from the download;
  then it checks the whole file's sha256 against the manifest and the switch renames it into place, as for a
  downloaded pack. The game, PackLoader and Go back keep seeing whole pack files.
- Cumulative against the base, never a chain (ADR 0193): a player on the base or on any earlier delta can rebuild,
  since entries are matched by content. An entry found nowhere (a damaged pack) means the whole pack is fetched.
- A delta.py refusal stays for a pack whose share of changed entries is unexpectedly high (a fresh import cache).
- Bug fixes ship from `main` like any update: whatever else landed since ships too; no fix branch off a release tag.

## Why
The user's idea: a delta should hold only the file that changed. Rebuilding (Fable's recommendation) keeps the
installed game byte-identical to the release, so the game needs no new mount rules and a new base finds every pack
already in place.

## Consequences
- Refines ADR 0193 (what a delta holds). FEAT.424 slices: tools/release/patch.py (make and apply) and delta.py
  emitting instructions; the launcher's rebuild with its free-space count (the pack's size while staging); a real
  two-build check.
- Reproducible builds (FIX.802) now matter for size, per entry, not for correctness.
- The world pack's few large per-bake files and the code pack still travel whole when they change.

## Alternatives considered
Patch packs mounted over the base (no local rewrite, but mount-order rules, deleted-file markers and a full download at
each new base); content-defined chunking; bsdiff or zstd patches (need the exact old file); Godot's own export patch
(diffs before packer.py's split and filters).

## Sources
FEAT.424; <storage>/release-delta/fable-patch-packs.md; docs/manual/releasing.md.
