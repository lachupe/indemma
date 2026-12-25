---
id: "FEAT.533"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.533 — Client guide for AI: one file made from the #help pages, and a Copy for AI button
## Goal and scope

The user, 2026-12-06, on the guide's page about the built-in client: "hint to use the AI, Link to comprehensive built
in client guilde for AI (where is it btw ;)". No such guide exists today; the nearest are docs/current/player-guide.md
("Typing commands"), the developer page docs/current/hud-and-input.md and the in-game `#help` pages.

Asked "Shall we may be offer some sort of MCP server for the game itself? And documentation or functions returning it
on the fly? What can we do", the user chose from three levels: "Ok, 1 and 2 sound good, skip 3".

1. **One guide file made from the `#help` pages** (the same source, so it cannot drift from the game): every `#`
   command with its syntax and a short example, the rules language (aliases, actions, gags, bindings, variables,
   buttons), bind contexts (play, while typing, in a window, everywhere), `press:`/`release:`/`hold:`, the profile
   layers (default < preset < Core's includes < Core < Character's includes < Character), and how old short aliases
   live beside WASD. Written for an AI reader. Shipped in the game folder and published beside the download.
2. **A "Copy for AI" button** (Settings › Keys and aliases, and `#help ai`): puts the guide on the clipboard, with an
   option to add the player's own aliases and bindings, to paste into any AI.

The newcomer guide (FEAT.442) links to it from its page on where MUME's words go.

Fact and owner: new: help.guide_text (the `#help` pages are the one source; the file is generated from them)

## Acceptance

- The file is generated from the `#help` pages by one command; a check fails when it is stale against them.
- Every built-in `#` command appears with its syntax; nothing in the file is written by hand beside the pages.
- "Copy for AI" copies the guide, and with the option on, the player's Core and Character rules too.
- The file ships in the release and is linked from FEAT.442's page.

## Validation

The staleness check in the gate; `#help ai` in a run copies text that matches the file.

## Decisions and evidence

- The user, 2026-12-06: "Ok, 1 and 2 sound good, skip 3". Level 3 was an MCP server inside the game (local only,
  off by default, never sending to MUME); not built.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: build with FEAT.442's wizard track (Release train)
Blockers / unverified: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
