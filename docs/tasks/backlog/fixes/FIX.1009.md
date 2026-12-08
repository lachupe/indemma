---
id: "FIX.1009"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1009 — Fresh install: the game lets the player log in while the first shader compile is unfinished, and nothing is drawn
## Goal and scope

The user, 2026-12-09 ~00:30, verbatim: "Hmmm, i did not finish compiling shaders the first time, but was allowed to login
into real game, while i was not able to see anything. Fresh install"

On a fresh install the first start compiles shaders (the warm-up, FIX.996 S10). Logging in to the real game was possible
before it finished, and the world was not drawn. Either the login waits for the warm-up (with its progress shown), or the
game draws what is ready and compiles the rest as it goes; never an empty world with no word why.

Ask the user: which build (release launcher or a checkout), which machine and renderer, and whether the view came back
after the compile ended.

## Acceptance

- On a fresh install, the player never stands in the real game with nothing drawn because the warm-up is still running.
