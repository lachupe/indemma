---
id: "FEAT.945"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
track: "Combat"
verification: {"judgement": "The lists of evasion gear and unread combat lines name their sources, and each line to be read has a ticket"}
topic_plan: "self"
fast_check: "Repeat the count over the saved logs"
deep_check: "none: research only"
---

# FEAT.945 — Find out more about evasion cloaks and the newer combat lines the client does not read
## Goal and scope

Request (the user, 2027-01-01): "Add a ticket to find out more about cloaks and new lines important for combat". Before it, 2026-12-31:
"Important combat addition of the later years ... Cloaks that let and tunics (there are a few) that i think might produce different
messages and let someone avoid being hit."
Outcome: a list of the evasion gear MUME has today with each message in its forms (wearer, attacker, onlooker), and a list of the newer
combat lines the client does not read, most important first. Research only. Each line worth reading gets its own fix ticket.
Background: [Equipment](../../client-language/equipment.md#gear-that-makes-a-blow-miss), FEAT.913; the fog line is FIX.2487.

Questions:

1. Which cloaks let the wearer avoid a blow, and what does MUME say? None is marked so in our item data.
2. What causes "A torrent of murky fog surrounds X as he steps just out of reach": a cloak, another item, a skill? Is it a bash avoided?
3. Which other lines in fights of the last years are not read?

How, cheapest first:

1. Run the parser over the fights in the saved logs of 2024 to 2026 (`keep/mume-logs` on arch) and count the lines it does not read.
   Leave out lines wrapped or recoloured by a player's own client, chat and prompts. The older logs tell which are new.
2. Look up cloaks on MumeDB and in MUME's news and help for elusion, evasion and "confuses attackers".
3. Add the open ones to the capture wishlist (`data/ui/capture_wishlist.json`), so the game keeps them while the user plays.
4. Ask the user only for what is left, in one go.

Constraints: no player names or chat in the records, the repository is public. No live test without the user. No parser change here.

## Acceptance

- Every evasion item found is listed with its source and its lines. A cloak nobody could confirm is listed as unconfirmed.
- The unread lines are listed with count, years, what they mean and whether the client should show them.
- Each line to be read has a ticket; the Equipment page is brought up to date.

## Validation

The list names the logs and the parser version it was made with, so that the count can be run again.

## Decisions and evidence

- Known by 2026-12-31: three tunics (ebony, grey, frayed), one message, read already. The fog line: two cases, both of 2026.

## Handoff / resume

Updated: 2027-01-01
Implemented: nothing.
Next action: step 1, the count over the logs.
Blockers / unverified: none.
