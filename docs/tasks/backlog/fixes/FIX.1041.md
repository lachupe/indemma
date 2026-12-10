---
id: "FIX.1041"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1041 — A found hidden way out of a cave frame still ends in rock: its patch stops 1.8 units past the side
## Goal and scope

Follow-up of MAPEDIT.1417 (branch fix/cave-way-out): every plain level way out of a cave-shell frame now opens onto its
outside cell (bake/frame_land.py frame_ways_out(), the shell's round mouth, the surround's way tile). Hidden ways out are
left with their flat rock end: 186 of the 436 ways out in shell frames are hidden. Opening them too tore their patches
(9-19 seam gaps, up to 9.5 units): a hidden way's patch ends END_PAST (1.8 units) past the side and is cut off at its far
end. So a hidden way out, once found, still ends in rock, as before. Make a hidden way out's patch reach the mouth, then
let frame_ways_out() take hidden ways too (one rule for every way out).

Real fault or stale test: a real fault, from the builder's census on the Python shell rebuild (notes
<storage>/tmp/hunt/caveout.md); not seen on a picture.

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
