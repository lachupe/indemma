---
id: "FIX.2282"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"
track: "House kit track"
verification: {"judgement": "The user or House kit judges before and after pictures of six models in the game's material"}
topic_plan: "self"
fast_check: "covering house lab tests of the affected tools"
deep_check: "game pictures of one Forlond and one Harlond room after the rebuild"
implementers: ["bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "fix/2282-linear-twice-1230"
worktree: "mume3d-hk-colours"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "machine": "archalpha", "worktree": "mume3d-hk-colours", "branch": "fix/2282-linear-twice-1230", "started": "2026-12-30T17:52:42Z"}
---

# FIX.2282 — 33 objects of Forlond and Harlond are drawn far darker than their colours say
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Before and after pictures of six affected models in the game's material, before left and after right.
- The affected models are drawn in the colours their makers wrote; geometry and anchors are unchanged.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Findings

Found by the House kit partner (HKP-S10-1, storage/topics/house-kit-proofread-1229/findings.md); read in the code by the House kit session: forlond_details.py and harlond_h2.py take srgb_hex from rivendell_landmarks, which already makes the colours linear, while the palette shader makes them linear again; the other Havens tools write plain sRGB. 15 props of Forlond and 18 of Harlond. Not seen in a picture yet: take one of each town first, since these were looked at and accepted; the lighter colours may need a judgement. Lesser: HKP-S10-3, S10-4 (flicker on the Hermit's Shack shutter 2124 and the pier barrier), S10-2, S10-6.

## Same class elsewhere

HKP-S11-3: tharbad_details.py (13 props) and tharbad_vessel.py use the same doubly converted colours; sent to the Tharbad session. The partner counts ten more tools that import that function.

## Tharbad part taken over

The Tharbad session asked House kit to take HKP-S11-3 (13 props, merchant vessel): colours only, geometry and anchors stay as they are.

## All tools with this fault

HKP-P2-1: rivendell_landmarks.srgb_hex returns linear colours; palette.gdshaderinc multiplies COLOR as sRGB and palette_opaque converts again (read in the shader; havens_small.srgb_hex, which the miniatures use, does not convert). 172 models of 18 tools; clean: alkarambar door-left/right, crystal-inlay(-single), the *_glow parts. Plan: one A/B picture of about six models first (makers may have tuned the hex by eye), then the one function and all rebuilds in one commit, House kit does all of it.

## Comparison 2026-12-30

Claim confirmed in the code for all 18 tools, and a 19th (dwarven_tomb.py): 173 models. Six models drawn before and after with the game's palette shader: storage/topics/house-kit-1228/colours/sheet.jpg (scripts beside it, table with hex values in table.txt of the run fix-2282-linear-twice-1230-1230-190841-3182154). Seen: Tharbad front, Bree oak and the books gain clearly; light woods (Forlond hull, Harlond counter, Lorien bookcase) and Rivendell's gold turn pale. Proposal to the user: correct all, and write the woods and golds a step deeper so that they stay warm. Waits for the user's answer; nothing recoloured yet.

## Note 2026-12-30

The user, 2026-12-30, on the colour sheet (six pairs, left as in the game, right corrected): 'I hope all on the right als lower model on the left are gone? They are too cartoonish, not fitting the style'. So the brighter colours are not wanted and nothing is recoloured. Read as the right column of the sheet (Harlond counter, Rivendell arcade window, Bree road oak) and the lower left one (Lorien bookcase); none of them is gone, all six still stand in the game. The fault is the models' own style, flat faces and flat colours: replacement goes to its own ticket.
