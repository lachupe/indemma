---
id: "FEAT.798"
kind: "feature"
status: "open"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "Hardening tickets"
verification: {"scenario": "A shut gate offers Open with Call or Say open on the quick bar, a group member being fought offers Rescue, and each leaves with its cause"}
topic_plan: "self"
fast_check: "door_row_smoke, rescue_call_smoke, quick_buttons_smoke"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer-opus-798b", "day": "2026-12-28", "sha": "0695f78387e6", "verdict": "land", "check": ["rescue_call_smoke", "quick_buttons_smoke", "door_row_smoke"], "source": "storage/readings/hardening-five-1227/review-798-0695f783.md", "topic": {}, "recorded_by": "4226e0d4-e9a4-5923-8a10-2806cc46daec"}
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "4226e0d4-e9a4-5923-8a10-2806cc46daec", "Hardening tickets", "Live-session-bugs", "indemma-fixer-s56"]
stage: "baking"
branch: "feat/798-quick-context-1227"
worktree: "mume3d-798"
stage_note: "package nb4a-1228"
assignment: {"session": "4226e0d4-e9a4-5923-8a10-2806cc46daec", "name": "Hardening tickets", "machine": "archalpha", "worktree": "mume3d-798", "branch": "feat/798-quick-context-1227", "started": "2026-12-27T22:51:28Z"}
---

# FEAT.798 — Refine contextual quick actions (doors call/say open, rescue friend in fight, etc.)
## Goal and scope

Request: The user (2026-12-26, reviewing the `the_action_panel` / `doors` guide slide):
> "Place a ticket to refine quick actions too, but promise the following in the card.
> The game offers quick actions based on the context. call and say open next to doors, rescue a friend in a fight etc"

Outcome: Refine the contextual quick action bar so the game automatically offers relevant, high-value context actions based on the current situation — e.g. `call` and `say open` next to doors (in addition to Open/Close/Lock/Unlock/Pick/Knock), `rescue <friend>` when a groupmate is engaged in a fight, and other context-driven actions. The guide card (`the_action_panel` / `doors.webp`) already promises this behavior as part of `FIX.1889`.
Depends on: none
Constraints: Quick actions appear on the quick action bar above the 12 slots and bind to `Alt+1`..`Alt+6` (user `#quick` actions continue to work alongside built-in contextual ones).

Fact and owner: UX & UI track (`src/runtime/hud/` quick action bar & door/combat context providers).

## Acceptance

- Near a door (especially a gate/secret/call-able door), the quick action bar offers contextual door actions including `call` and `say open` where applicable.
- During a fight when a group member / friend is being hit, the quick action bar offers a `Rescue <name>` quick action.
- Other contextual quick actions (flee/escape, door actions, etc.) follow the same clean priority and auto-hide when the context ends.

## Validation

- Quick action bar unit/smoke tests covering door context (`call`, `say open`) and combat friend-rescue context.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Rescue rule 2026-12-27

User on the plain Rescue button: "Just keep quick action rescue, if you have a rescue skill may be. As soon as your group member is fighting someone in the room." Being built: the plain button needs the rescue skill (shown while the skills are not read) and stands as soon as a member fights or is fought. Open question to the user: whether the asked and hurt buttons of ADR 0347 ("Keep both on the quick panel, one asking, one clients things needs resquing") go. Same message: "Add action to protect on right click on a GROUP MEMBER." The code at 62c075e103 already offers Protect for player members in the group card's right-click menu (GroupFrames.member_offers) and on the figure (figure_offers), not for creatures in the group and not while the member and the player fight each other.

## Note 2026-12-28

Built; joint branch feat/hardening-five-1228 @ 4af3c9db5a (FEAT.798, FEAT.812 with FIX.2123, one test timing commit). Tests and one fresh review running. Notes: <storage>/readings/hardening-five-1227/FEAT.798.md

## Note 2026-12-28

feat/hardening-five-1228 is withdrawn: its fresh review says FIX FIRST for FEAT.798 (an Alt number moves to another friend in a fight). Proposed that the owner, Hardening tickets, takes the useful parts of feat/quick-actions-798-1227 @ cb5f7c86eb.

## Split and number fault 2026-12-28

Agreed with Live session bugs: this ticket and FEAT.797 are with Hardening tickets on feat/798-quick-context-1227; feat/quick-actions-798-1227 is not to be landed. Being fixed: a rescue button's Alt number passed from one member to another; now one button per member, which keeps its number, always with that member's word.

## Independent review 2026-12-28 · 0695f78387e6 · indemma-reviewer-opus-798b

- reviewer: indemma-reviewer-opus-798b
- day: 2026-12-28
- sha: 0695f78387e6
- verdict: land
- check: rescue_call_smoke, quick_buttons_smoke, door_row_smoke
- source: storage/readings/hardening-five-1227/review-798-0695f783.md
- recorded_by: 4226e0d4-e9a4-5923-8a10-2806cc46daec
