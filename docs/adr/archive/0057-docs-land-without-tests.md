# 0057 — Docs and ticket-record branches land without tests
Status: superseded by 0515
Date: 2026-11-12   Decided by: the user
Tags: landing, docs, process

## The user's words
> How are you landing the docs? They don't need testing

## Decision
A branch whose diff is only text (`*.md`, docs/, ticket records) lands with `tools/land.sh --no-tests`, without a gate.
Anything touching code or data keeps the gate.

## Why
Quick gates (34-130 s plus queue waits) were run on pure record and doc branches for nothing.

## Sources
The coordinator's notes, 2026-11-12.
