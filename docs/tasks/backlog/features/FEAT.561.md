---
id: "FEAT.561"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.561 — My tickets: every player sees the status of what they reported (design note, not built)
## Goal and scope

Design note only, not built (the user, 2026-12-08, asked for it to be filed).

A "My tickets" view in the client for every player: what they reported (map requests, feedback) and its status in plain words (received, looked at, being fixed, fixed in release X.Y.Z, not taken, with the reason in one line).

Needs the Worker side (the Cloudflare requests Worker): it keeps a record only until it is processed and then deletes it (finds.py), so a status list needs a small status store keyed by request id, written by `tools/finds.py` when a request is accepted, rejected or its ticket closes, and read by the client with the install id as the key. Identity: the install id (secret to the player, never committed) plus the optional credit name for display; no accounts. A player sees only requests of their own install.

## Acceptance

- To be written with the user once the Worker design is agreed.

## Validation

Not yet.

## Decisions and evidence

The status text for "fixed in release X.Y.Z" can come from the same release notes machinery (FEAT.558). Privacy: nothing a player did not send is stored; a request can be forgotten by its player.

## Handoff / resume

Updated: 2026-12-08
Next action: none; waits for the user.
Blockers / unverified: design only.
