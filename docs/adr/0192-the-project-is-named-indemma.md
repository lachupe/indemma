# 0192 — The project is named Indemma
Status: accepted
Date: 2026-11-30   Decided by: the user
Tags: project, naming   Tickets: none

## The user's words
2026-11-30, to the Release build session: "Official rename (or rather official name of) the project is going to be
Indemma", with the logo, "Indemma in tengwar" (docs/brand/indemma-tengwar.png). "Send this out to everyone over
coordinator, add ADR."

## Context
"mume3d" was a working name, the repository's and the folders'. A release for players, the launcher, the public
releases repository and the library names (ADR 0188 waited for "the project rename") need the name players see.

## Decision
- The project's official name is **Indemma**. Its logo is the name in tengwar, docs/brand/indemma-tengwar.png.
- Player-facing text uses Indemma from now on: the window title, the launcher, release names, the public releases
  repository, and the about and credits pages.
- Renaming repositories, folders, the executable, the user folder (user://, ~/.local/share/mume3d) and code
  identifiers is NOT part of this record. Each is its own step with its own ticket, because moving a player's user
  folder or a repository has costs of its own. Until then "mume3d" stays the internal name in paths and code.

## Why
One name for players, chosen by the user; the internal rename is done in steps so nothing breaks.

## Consequences
- Release work (FEAT.418, FEAT.424 launcher) names things Indemma.
- A ticket lists the player-facing places that still say mume3d.
