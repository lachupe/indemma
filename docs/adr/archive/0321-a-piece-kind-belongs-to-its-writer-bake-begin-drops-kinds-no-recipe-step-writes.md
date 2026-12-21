# 0321 — A piece kind belongs to its writer; bake begin drops kinds no recipe step writes

Status: superseded by 0472
Date: 2026-12-11  
Decided by: Bake reshaping's one-owner design, built by the Bug Fixes session (asked by the user: "drop kinds no step owns")  
Tags: bake, architecture, store  
Ticket: [FIX.990](../../tasks/backlog/fixes/FIX.990.md)

## Context

A kind whose step was retired stayed in the piece store for good. A first version declared every step's kinds in a second
hand list in the step manifest (PIECE_KINDS, PIECE_PATTERNS). After [ADR 0324](0324-a-code-set-holds-the-code-that-ran-for-its-step-and-decides-its-output.md)
a step is declared only in its row of bake/folders.json, so a second list would be a second owner of the same fact.

## Decision

Every piece already carries its writer (`by`), and the store's guard keeps one writer a kind (FEAT.517). The ownership is
that writer; there is no list. Bake begin (`bake_store_driver.begin`), in the ingest's own transaction, drops every kind
whose writer is no step of the recipe: the ingest, a release step's record (`step_run.step_name`), or a store name with a
row in the step manifest (`manifest.code_row`, the longest dotted prefix: `planes.land.join.banks` is `planes`). Its
pieces and outputs index lines go; the journal keeps their history. Opening the store drops nothing; readers open it
read-only. A test checks that every kind a recorded release step read or wrote has one writer, a recipe step, so the drop
can never make a kept step run again.

A kind a live step stopped writing keeps its writer; that step removes it itself (the edge step's retired kinds).

This refines [ADR 0256](0256-bake-results-live-in-a-local-piece-store-inputs-stay-text-in-git.md) and
[ADR 0314](0314-each-bake-step-owns-a-code-folder-and-each-kept-piece-is-keyed-by-the.md).
