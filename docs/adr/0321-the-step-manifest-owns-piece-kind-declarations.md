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

Each step's output kinds are declared in the step manifest, with patterns for kinds derived at runtime. The store uses that
declaration to guard writes and removals. A writable open drops every undeclared kind and its entries in the outputs index.
The journal keeps its history. A read-only open leaves the store intact.

This refines [ADR 0256](0256-bake-results-live-in-a-local-piece-store-inputs-stay-text-in-git.md) and
[ADR 0314](0314-each-bake-step-owns-a-code-folder-and-each-kept-piece-is-keyed-by-the.md).
