# 0031 — Mobile on integrated GPUs, Forward+ on discrete; Compatibility is a fallback, not a target
Status: accepted
Date: 2026-11-01; web noted 2026-11-15   Decided by: the user
Tags: rendering, performance

## The user's words
> we want the best and quickest results on normal systems

## Decision
Mobile is the automatic renderer on integrated GPUs, Forward+ on discrete GPUs. Compatibility stays a fallback and the web
renderer but is not a target: a feature that does not work on it gets a switch to disable it and a line in a list of such
features, nothing more. Default render resolution is 100% on every adapter; default model texture detail is High;
explicit settings are respected. The web is not a priority (2026-11-15); the ThinkPad laptop is the performance target.

## Why
The best and quickest results on normal systems.

## Sources
docs/decisions/current-project-decisions.md "Readability, discovery and figures"; docs/renderer-choice.md; the
coordinator's notes, 2026-11-15.
