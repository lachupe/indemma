# 0437 — Third-party reviews use a paste-and-download bundle and always ask the user first
Status: accepted
Date: 2026-12-19   Decided by: the user
Tags: process, review, agents, tooling   Tickets: FEAT.685

## Evidence
The user, 2026-12-19, approving the paste-and-download external review tool design:
"Ok, build it and propose and third party reviewer for some changes? Ask me first though, as I might be not there"

## Context
Local provider quotas can run low while non-visual diffs, logs, documentation audits, and landed ticket reviews wait.
Third-party chat reviewers such as ChatGPT Instant cannot access local checkouts, run tests, or inspect `<keep>/`
pictures, and Indemma records live on `ledger` rather than `main` (ADR 0400), so raw `main` links miss tickets and ADRs.

## Decision
Third-party reviewers (such as ChatGPT Instant) may be used through `tools/ext_review.py` in two modes:

1. **Advisory mode** (`pack diff`, `pack logs`, `pack adr-audit`, or `pack ticket --advisory`): bundles are saved under
   `<storage>/reports/ext-review/<run_id>/`, ingested reports stay there, and `--apply` is refused.
2. **Formal ticket mode** (`pack ticket ID...`): bundles inline the ticket, topic acceptance, commit diff, covering
   tests, and `tools/ticket_review.py prepare` template alongside pinned GitHub links (`main`/commit SHA for code,
   `ledger` SHA for records). The reviewer returns a downloadable Markdown file delimited by
   `<!-- INDEMMA-REVIEW-BEGIN:<run_id> -->` and `<!-- INDEMMA-REVIEW-END:<run_id> -->`.
   `tools/ext_review.py ingest` validates markers, JSON, scope fingerprint, and unchanged criteria without mutating
   tickets; formal records are written via `tools/ticket_review.py apply --reviewer=external:<name>` only when the user
   confirms with `--apply`.

`tools/ticket_review.py apply --reviewer=...` accepts only `^external:[A-Za-z0-9._-]{2,40}$` and retains all existing
self-review, scope, and criteria checks.

Agents and the coordinator may propose a third-party reviewer for suitable non-visual or quota-constrained changes
(`tools/ext_review.py propose`), must ask the user first before packing or relying on one, and must never block
queues or ticket progress waiting for the user when they are away.

## Why
Offloads suitable non-visual reviews from constrained coding-agent quotas while preserving ADR 0371's exact criteria
and provenance rules, protecting against fabricated or unverified passes via user confirmation, and preventing idle
waits when the user is absent.

## Consequences
- Extends ADRs 0160 and 0371 with an optional external review path without replacing local fresh reviewers.
- No automated browser scraping, unofficial APIs, or unattended third-party closure is introduced.
- Manual commands live in `docs/manual/external-review.md` and are referenced from `indemma-review` and `docs/agent-workflow.md`.

## Sources
FEAT.685; the user's session decision, 2026-12-19; ADRs 0160, 0371, 0400.
