---
id: "FEAT.411"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.576"
closed: "2026-12-21"
---

# FEAT.411 — Settings profiles: pick which shipped/own rule sets a character loads, at creation and from the profile card
## Goal and scope

The user, 2026-11-29: "We need to check the config loading track. When user is created, when profile is clicked -
there should be some proper and easy ways to select users settings profile."

Today (main, after FEAT.394 / ADR 0159) a character's rules come from four places, each set a different way:
- the shipped default and a key preset (classic, f3-target, Indemma), set in Settings;
- the include files (shipped aza, doors, gear; the player's own include/NAME.txt), only by typing `#include NAME` in a
  rules file or the Keys window;
- the creation screen's "Start from" (Defaults, my Core rules, another character's rules) with group ticks, which COPIES
  files once (profile_screen.gd copy_rules), so later changes to the source never reach the new character;
- the class starter files (data/profiles/classes/<class>), copied once.
Clicking a profile on the profile screen shows nothing about its rules.

Proposal (to confirm with the user, mock-up first):
1. One "Settings" field on the creation screen and on the profile card: a list of tick boxes, one per include file
   found (shipped and the player's own), each with its one-line description (the file's first comment line), plus the
   key preset. Ticked = an `#include NAME` line in that character's rules (a link, not a copy: edits to aza.txt reach
   every character that includes it). The Core's own includes shown greyed as "from Core".
2. "Start from another character" becomes "the same settings as <character>": its include list and preset, linked;
   copying its own lines stays an option ("copy its own aliases and keys").
3. The profile card (a click on a profile) shows the character's layers in order (shipped < preset < includes < Core <
   Character) with counts, and an "Edit settings" button that opens the same tick list.
4. A player's own include file can be made from the Keys window ("Save these as a settings file…"), so the user's
   "aza" pattern is open to everyone.

## Acceptance

- Creating a character, the player picks settings files by name and sees what each is; the result is `#include`
  lines, not copies.
- Clicking a profile shows and changes the same choice without typing a command.
- A smoke creates a profile with two ticked includes and checks the layer order and that editing the include file
  changes that character's rules.

## Validation

profile screen smokes, the config layer smokes (FEAT.394), a capture of the creation screen and the profile card;
quick_gate. No bake.

## Decisions and evidence

- Layers and #include: FEAT.394, ADR 0159. The user's earlier ask (2026-11-29): core shipped, "aza" personal, then a
  small character file.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Superseded 2026-12-21 by FEAT.576

Copied templates replaced links (ADR 0302, 0304, 0305). Audit 2026-12-21, reviewed by Fable.
