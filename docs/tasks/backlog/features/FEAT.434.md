---
id: "FEAT.434"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "82d26018587e 2026-12-13"
asked_user: "2026-12-16 82d26018587e 50d34be3d19c00fb the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
---

# FEAT.434 — Inventory and character sheet laid out by task (dialogs review page 4)
## Goal and scope

The user, 2026-11-30 (via the coordinator, the laptop channel): a Codex review of the UI dialogs, to be turned into tickets, one per root cause, with an order. The review: `docs/reviews/mume3d-dialogs-ux-review.pdf` (8 pages, main aa61ddb92). Order of the set: FIX.739 and FEAT.431 together (tried first on the shop, Log off and Settings, as the review proposes), then FEAT.432, FEAT.433, FEAT.434, FEAT.435, FEAT.436, FEAT.437, FEAT.438.

Review page 4: the doll, container tabs, list and grid controls, Ground, Room and Actions occupy different parts of the
inventory; the character sheet gives abilities, progress, identity, purse, languages, effects and wounds the same
weight. Wanted: the doll beside the carried list at wide sizes and an Equipment / Carried switch when narrow; search and
view modes in one list toolbar; Ground as a labelled drawer; room recipients near Give (item, destination, quantity,
then Give [quantity]); Wear, Move and Pour name the source item and their destination (Wear here, Move here, Pour here);
Get all shows the count or keyword and target first; Cancel remaining distinct from closing; the loot list keeps its
single-row pickup and a sticky bulk action. The sheet leads with name, level and vitals, groups combat and survival,
then character details, keeps the ability grid, and shows freshness by the stale sections.

Standing references: docs/current/ui-style.md, docs/current/hud-and-input.md, ADR 0016, ADR 0165. Colours from HudStyle, never literals; no new play-mode tooltips; the room panel is never covered (the large map excepted).

## Acceptance

- The review's page 4 layout at wide and narrow sizes, built on FIX.739, FEAT.431 and FEAT.433.

## Validation

inventory, sheet and loot smokes; captures (--windows, --sheet); quick_gate.

## Plan (2026-12-01, the UI worker)

1. Inventory, wide and narrow: `InventoryWindow.fit_width(width)` (the sheet passes the width its region gives,
   `SheetHost.fit_width()` from `Hud.place_sheet()`): wide, the doll beside the carried list as now; narrower than both
   columns need, one column at a time behind an Equipment / Carried switch in the sheet's head (a drag resting on the
   switch flips it, as on Room).
2. Ground a labelled drawer: "Ground (N) ▾/▸", its empty state through `ActionReceipt.show_empty()` (FEAT.433).
3. The chooser (Move to…, Choose wear slot…, Give to…, Pour into…): titled by the source item, a line naming source and
   destination once one is chosen, a quantity for a stack's Give/Move, and the action named by what it does: Wear here,
   Move here, Pour here, Give [N].
4. Get all: the menu names the count and the container first ("Get all 5 from Pouch"); the keyword dialog's title and
   button name the keyword and container ("Get all.flask from Pouch"). Cancel remaining names what is left and wears
   the warning colour, apart from the sheet's "×".
5. Loot: rows still take one at a time; Grab all, in the foot under the scrolled list, names the count ("Grab all 5").
6. Character sheet: a lead band (name, level, class; hit points, mana, moves), then "Combat and survival" (abilities
   grid, fight; wounds, effects, burden), then "Character" (person, languages and skills; progress, purse). Freshness:
   a dot only on a part that is not fresh, and a head line naming the out-of-date parts ("Out of date: Fight, Purse").
7. Smokes: inventory_layout_smoke (wide/narrow switch, ground drawer, chooser words, Get all words) and
   character_sheet_smoke grows the lead band and the freshness line; loot_dialog_smoke the counted Grab all.

## Answer 2026-12-09

Asked: a narrow inventory opens on Carried; open on Equipment instead?

The user, 2026-12-09: "Carried is the inventory, this is how its called in the game. Usually they are always together.
Even examine shows inventory on someone you examine, if you have steal skill, for example."

Asked next whether the small window size should always be narrow, the user, 2026-12-09: "q2: do not use narrow at all
then. I recall we had a full examine for players and mobs with equipment look too?" and "Q3 keep as built I think i am
on about the smallest size screen we want to support".

So: the list is named "Inventory", the game's own word, not "Carried". Equipment and inventory are shown together:
the one-at-a-time layout behind a switch is not wanted. The smallest screen to support is the user's own; both parts
must fit side by side there, and if they do at every supported size the narrow layout and its switch are removed
(this session's reading; the owner checks the fit at the small window size of ADR 0194 before deleting). The examine
dialog (ExaminePopup, FEAT.58) already shows a figure's equipment and, for a thief's peek, its inventory.

Asked whether "Stop waiting" (Cancel remaining with no step left to cancel) is kept or hidden, the user, 2026-12-09:
"Why would get all send several commands? it must be literal \"get all containername\"" (it is: one `get all
<container>`; the several-step runs are others, such as giving several copies) and "And waiting should never block
the actual game. I must be able to hit escape and get into the fight happening in the game etc".

So, a rule for every several-step inventory action: its waiting never holds back the game; Escape leaves it at once
and the player's own commands and keys go out while it waits. In the code today Escape closes the inventory and
closing cancels the unsent steps (Inventory, "Inventory closed; remaining commands cancelled."); NOT verified here:
that typed commands and keys pass while a step waits for its reply. The owner checks that with a smoke and fixes it
if they do not. With Escape as the way out, "Stop waiting" is hidden when no step is left (decided by Fable,
2026-12-09, from the user's rule; the user did not pick between the two).

The user, 2026-12-09, on the same: "q4 Escape button should be the one able to cancel sending". So Escape is the
control that cancels a several-step run's sending; the Fable decision above (hide "Stop waiting") stands with it.

Asked whether the sheet's "Vitals" title is kept, the user, 2026-12-09: "q5 I'd put this part below, it is the least
interesting on the character sheet probably. Users see their HP mana moves on score all the time."

So: the hit points, mana and moves part moves from the top of the character sheet to its bottom; the sheet leads with
what the player does not already see all the time. The title was not picked; "Vitals" stays (decided by Fable,
2026-12-09: the part is no longer prominent, and the word is plain).

## Decisions and evidence

Review page 4 (sheet_host.gd, character_sheet_window.gd, inventory_window.gd, inventory_operations.gd, loot_dialog.gd).

## Handoff / resume

Updated: 2026-12-01 CET
Commit: feat/ui-434 (see git log)
Implemented: InventoryWindow wide/narrow (fit_width(), Equipment / Carried switch, give mode shows Carried; SheetHost.fit_width()
from Hud.place_sheet()); the Ground drawer labelled with its count; the chooser names source, destination and amount (Wear
here, Move here, Pour here, Give N; a quantity for a stack's Move or Give); Get all and the keyword dialog name count, keyword
and container; Cancel remaining names the steps left, in warning; the loot's Grab all names its count (the foot stays under
the scrolled list); the character sheet leads with name, level, class and vitals, groups "Combat and survival" and
"Character", and names the out-of-date parts (only their dots show). Also fixed: show_sheet() with no sheet assigned an
untyped array to a typed one (a script error). docs/current/ui-style.md "Laid out by task".
Validation: inventory_layout_smoke (new), loot_dialog_smoke, inventory_visual_smoke, inventory_actions_smoke,
window_frame_smoke pass; character_sheet_smoke in the gate (it needs the map); quick_gate.
Next action: land; then FEAT.435.
Blockers / unverified: no picture taken (--windows, --sheet captures are the verifier's); room recipients still live in the
Room drawer beside give mode (the chooser's Give to… is offered only offline, as before); the review's single list toolbar
was already one row (search, type, sort, view, stack), left as it was.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/ui-434
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Answer 2026-12-08

The question: The sheet hides the dot of every fresh part and names the out-of-date ones in a warning line under the lead ("Out of date: Fight, Purse · Refresh asks again"); keep that, or keep a dot on every part?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> which dot?
