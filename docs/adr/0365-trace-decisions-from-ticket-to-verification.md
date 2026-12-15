# 0365 — Start from the assigned ticket and trace decisions through verification
Status: accepted
Date: 2026-12-15   Decided by: the user (goal), Codex (implementation)
Tags: process, sessions, tickets   Tickets: FIX.1155

## The user's words

> What may lead to lost token, lost focus, unclear goals.
> Session not caring about the rules set in adr, decign docs, original decisions.

> Make it clean, lean, understandable and easy to follow.

## Decision

Use the current goal and one ticket to locate the original request, later answers, applicable decisions
and acceptance checks. Carry these references into the handoff. Keep the current order in goals and link
from the roadmap. Dated handovers preserve evidence and confer no authority.

## Why

Different lists gave different priorities. Startup replayed old broadcasts and handovers. A records-only
correction routed three client tickets into test-only closure. A named test in a discussion of another
ticket could count as proof.

## Consequences

The [ticket procedure](../agents/issue-tracker.md) owns refinement and routing. A brief helps locate
sources but cannot establish intent. Read the applicable decisions and design before an edit.
For ADR 0222, the landing must establish test-only scope and the gate must cover the fix. A retrospective
ticket update alone cannot establish that scope. A proof run checks the landing's recorded tests on main.
The acceptance routes in ADRs 0294 and 0345 remain available.
