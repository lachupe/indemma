---
id: "FIX.1113"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0f4007869be1 2026-12-12"
asked_user: "2026-12-16 0f4007869be1 55bcc1a5776b7d59 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# FIX.1113 — Character setup page: name the profile import, keys layout and discovery choices so a player understands them
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## The user's words (2026-12-12, character setup after v0.2.0)

"The profile selection right below should be called something like Aliases, Bindings
Selector "Import from: "Build in templates"
Keys layout "default" only, i dont know the other options
Discovery options below it are confusing."

## Wanted

1. The profile selector below the character: labelled for what it brings (aliases, bindings), as "Import from:" with the first choice "Built-in templates".
2. Keys layout: only "default" offered.
3. The discovery options: worded so a new player understands what each does (wording to the user before landing).

## The user's answer on the draft wording (2026-12-12, relayed by the Coordinator)

"No, every character has existing selector, either he imports from other profile or he imports built ins. There is an
additional selector here though - with default some keypad F3 or something. This one is unnecessary, we only have
default shipped settings and shouldnt have more"

Done on fix/char-setup-1112: "Import from" has two choices, "Built-in templates" (the default for every new character,
online too) and "Another profile"; "My profile" and "Nothing (as shipped)" are gone with their code (START_MINE,
START_DEFAULTS). The keys layout selector is gone, and with it ConfigTree.key_layouts() and start_character()'s
includes: a new character's file is #include core and its class template. The Discovery wording stands (no objection).
The include files keys-classic and keys-f3-target stay in data/config/system/include for a hand-written #include.

