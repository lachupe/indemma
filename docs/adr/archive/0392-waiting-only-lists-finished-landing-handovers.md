# 0392 — Waiting only lists finished landing handovers
Status: superseded by 0509
Date: 2026-12-16   Decided by: the user
Tags: process, sessions, tooling   Tickets: FIX.1178

## Evidence

The user clarified “If there is an open branch, which was not finished and not handed over, it is not waiting”.

## Decision

Waiting lists finished work explicitly submitted for testing and landing. Use a tracked coordinator
request with PLEASE LAND or LAND PLEASE, the pushed branch and matching revision. Keep a queued
handover visible until package pickup. Exclude holds, superseded requests and completed work.

## Why

Branch age, local edits, gate checks and machine job queues do not establish readiness to land.

## Consequences

Show machine waits separately in Job queue. Keep unfinished branches visible in Branch activity.
