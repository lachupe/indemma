# 0283 — Before 1.0 a release that adds a platform is a new base
Status: superseded by 0475
Date: 2026-12-06   Decided by: the user (via the coordinator)
Tags: release   Tickets: FEAT.426

## The user's words
> We need all 3 platforms

Asked how macOS gets into v0.1.0 when the v0.1.0 update could not carry it, the user chose "v0.1.0 as a new base".

## Context
v0.0.1, the base on GitHub Releases, holds Linux and Windows. v0.1.0 was built as a delta over it (1.76 GB, 68 % of the
base's download). A delta cannot bring an engine for a platform its base lacks (tools/release/delta.py), and macOS
(ADR 0278) is new in v0.1.0.

## Decision
v0.1.0 is published as a base with all three platforms (tools/release/publish_base.py, a draft the user publishes),
not as a delta. Before 1.0, a release that adds a platform is a new base under its own version, without a new MAJOR.
From 1.0 the rule of docs/manual/releasing.md stands: a new base is a new MAJOR.

## Why
Mac players need a base to install, and a delta this large was near the point where a new base is due anyway.

## Consequences
Refines ADR 0193's "a new MAJOR is a new base" for versions before 1.0. Linux and Windows launchers fetch only the
packs whose versions changed; the old v0.0.1 base stays on GitHub. The next updates are deltas over v0.1.0.

## Sources
tools/release/delta.py, tools/release/publish_base.py, docs/manual/releasing.md; the coordinator's notes, 2026-12-06.
