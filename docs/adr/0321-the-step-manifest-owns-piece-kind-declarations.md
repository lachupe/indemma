# 0321 — The step manifest owns piece-kind declarations

Status: accepted  
Date: 2026-12-11  
Decided by: the Bug Fixes session (asked by the user: "drop kinds no step owns")  
Tags: bake, architecture, store  
Ticket: [FIX.990](../tasks/backlog/fixes/FIX.990.md)

## Context

The FEAT.517 guard read the writer recorded on a stored piece. That writer survived the retirement of its step or output,
so the store could not detect orphan kinds. The edge transformer tracked individual retirements in its own list.

## Decision

Each step's output kinds are declared in the step manifest. The tiled and land-pass families use the stage and pass names
shared with the world driver. The release receipt kinds follow the recipe's steps that keep results. The command-line
parsers validate stage and store names before starting a job. The store uses the manifest to guard writes and removals.
The bake driver's `begin()` drops undeclared kinds and their outputs index entries in the ingest transaction. The
journal keeps its history. Opening the store leaves the pieces intact on both read-only and writable connections.

This refines [ADR 0256](0256-bake-results-live-in-a-local-piece-store-inputs-stay-text-in-git.md) and
[ADR 0314](0314-each-bake-step-owns-a-code-folder-and-each-kept-piece-is-keyed-by-the.md).
