# 0367 — Keep project guides factual and archive fully superseded decisions
Status: accepted
Date: 2026-12-15   Decided by: the user (scope), Codex (archive layout)
Tags: process, documentation   Tickets: FIX.1155

## Evidence

Documentation follow-up to the session workflow review, 2026-12-15.

> Keep it real, just facts, goals and current setup.

## Decision

The README states the project's purpose, maturity, installation options and build dependencies.
Guides describe current behavior and link to their sources. Omit personal commentary, private
prompts and pasted conversations. Keep the exact wording needed to interpret a decision or verify
a request at its source. Preserve ticket evidence, consent and attribution.

Archive a decision when later decisions replace it in full. Keep partial decisions in the active
index and identify what changed. Separate proposals from accepted decisions.

## Why

Outdated instructions and missing entries can lead readers to apply a retired rule.

## Consequences

The [index](INDEX.md) and [archive](archive/README.md) account for each number once.
Ticket briefs follow earlier references through to their replacements. ADRs 0006, 0201 and 0365
still govern requests, permissions and verification.
