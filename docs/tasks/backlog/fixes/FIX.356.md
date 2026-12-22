---
id: "FIX.356"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-03"
---

# FIX.356 — Shop window on a fresh login: Yours says 'Inventory not known yet', the purse reads 0c, Mend and resize is blank
## Goal and scope

Live test 2026-11-02 at the King's Armoury (Idwar, right after a login; pictures storage/play-test/out/shots/t2.png, t4.png, t5.png):
- Yours says "Inventory not known yet." until the inventory window has been opened once; the shop never asks for the carried list
  itself. After the inventory was read the tab filled correctly ("Nothing carried that this shop would buy.").
- The purse reads "Purse 0c" although Idwar has 5s 28c: the figure is unknown after a login but is shown as zero money
  (FIX.350 is the same field after a deal).
- Mend and resize (an armourer's tab) is blank: no rows and no sentence ("Nothing of yours needs mending", or the same
  "Inventory not known yet.").
- The window's height changes with each tab (about 35 px), so the tab row moves under the pointer between clicks.

## Acceptance

- Opening a shop reads the inventory (the same auto line the inventory window uses) when it is not known, and says so meanwhile.
- An unknown purse is shown as unknown ("Purse ?"), not "0c".
- Every tab says why it is empty.
- The tab row keeps its place when switching tabs.

## Validation

shop_window_smoke / trade_windows_smoke cases (a fresh session, tabs, purse text); live repeat after a login.

## Handoff / resume

Updated: 2026-11-02 (play-test session)
Commit: none
Implemented: fix/play-test-bugs-1102-2 (a shop reads the carried list and the purse after its first list; an unknown purse keeps its dash, the 0c came from stat's gold alone; the Mend tab lists the carried items or says why not)
Validation: verified live 2026-11-02 (Yours and the purse known on opening after a fresh login, the Mend tab filled at the weaponsmith); the tab-height shift is NOT fixed
Next action: the tab row keeps its place when switching tabs (window height differs per tab); then close
Blockers / unverified: none

Verified live 2026-11-03 (Idwar, The King's Armoury, fix/play-test-bugs-1102-2 at ab5dfcdfe): For sale, Yours and Mend and resize keep the window's height and the tab row's place (the three panes are
TAB_HEIGHT high and the narrowing row keeps its space); Yours and Mend say why they are empty; the purse is known on opening. Closed on the user's word.

