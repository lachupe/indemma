---
id: "FEAT.559"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.559 — Opt-in credit name: a player may be thanked by name in the release notes
## Goal and scope

The user, 2026-12-08: "Do we have a char name in ticket report? Actually not just mapedit!, for the guy who reported ticket originally, mark the ticket and say thank you."

Today a ticket from a player carries only a short install tag (`remote.install`, 8 characters) and the client version; the character name stays in the raw records in keep/ (tools/finds.py). So the release notes cannot honestly thank a person by name and must not guess one.

Proposal (needs the user's word; ADR 0296 is "proposed" until then): an opt-in "credit name" a player may set in the client (Settings, empty by default, "Thank me by this name in release notes; leave empty to be named 'a player'"). It travels with the request (map requests and bug reports) as the optional field `credit_name`, is stored in the ticket's front matter as `credit_name: "..."` and used by `tools/release/notes.py` for the Thank you section; without it the notes say "a player".

Built now (the smallest safe part, nothing player-facing): `tools/finds.py` copies a `credit_name` string from a request (trimmed, at most 40 characters, no control characters or markup) into the ticket's front matter when the record has one; the notes draft reads it. Not built: the client setting, sending the field, the Worker accepting it, a bug-report ticket path. Those need the user's word.

Fact and owner: new: ticket.credit_name (owner tools/finds.py:credit_name).

## Acceptance

- A request with a valid `credit_name` files a ticket with `credit_name`; one without files none; an invalid one is dropped, never filed as it is.
- Notes never print a name that is not a `credit_name`.

## Validation

tests/test_finds_pull.py.

## Decisions and evidence

Privacy rule (AGENTS.md): no character names or install ids in committed text without opt-in. The credit name is the opt-in, free text chosen by the player, not the character name unless the player types it.

## Handoff / resume

Updated: 2026-12-08
Next action: the user confirms ADR 0296; then the client setting, the field in the request, the Worker's validation (services/requests-worker).
Blockers / unverified: needs the user's word beyond the finds.py field.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
