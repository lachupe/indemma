# 0371 — Refine and independently review every new ticket against topic and regression criteria
Status: accepted, revised in part by 0455, 0521
Date: 2026-12-15   Decided by: the user (review scope), Codex (workflow)
Tags: process, tickets, tests, agents   Tickets: FEAT.621

## Decision

Resolve ambiguity before starting. Keep the current user decisions and critical constraints in the topic plan
and ticket. Define topic and ticket acceptance separately. A focused regression check is required. Add deeper
coverage where useful and feasible or record why it adds little. An intermediate migration test cannot replace
a required end state.

On 2026-12-15 the user chose “Every new ticket, batch related reviews”. This includes tools-only work.
A fresh reviewer checks each criterion and existing behaviour before completion. Each ticket keeps an
individual verdict tied to its landing, reviewer, model, checks and evidence. Missing capacity leaves review
pending. Different sessions of the same model can provide independent review when another model is unavailable.
This revises the reviewer selection in ADR 0160 and adds review before closure to ADR 0222.
Observe provider capacity and reset times only where reported. An installed CLI proves neither sign-in nor quota.

## Reason

Bake isolation tests can pass with intermediate files even when the goal requires store-only transfers.
A new feature can satisfy its example and still regress a caller. The reviewer must examine both.
The existing backlog retains the treatment in ADR 0370.
