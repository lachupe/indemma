# 0485 — Use what exists first, spend only on the user's yes, and keep every raw source in keep/
Status: accepted
Date: 2026-12-21 (merge; the decisions date from 2026-10-22 to 2026-11-28)   Decided by: the user
Tags: models, meshy, spending, store, assets, landing   Tickets: FEAT.91
Replaces: 0024, 0026, 0058, 0111, 0152, 0153

## Evidence
- 2026-10-25: "please do first round as schematic, if possible. To show how it might look like and then we will look for models."
- 2026-11-12: "rescale proved to be not worth it."
- 2026-11-28: "a bit interested in the price for kits, or sets, but no need to lead the bookkeeping." "We will make a backup, no copies to laptop."

## Decision
**Before asking for a model**
1. Check the models already generated and the catalogues before any new model list, and the model census (`tools/model_census.py`) before calling a model unused. Place what exists before buying. (from 0058)
2. Mark each row of a model list ready, retexture fit or new, in that order, with a credit estimate. A match that needs scaling is new, not a fit. A retexture-only fit stays a fit but needs the user's yes. (from 0111)

**Spending**

3. A first round is built from generated meshes and existing kits, with pictures for the user. Candidate pieces for Meshy are listed in the record and never generated before the user picks. (from 0026)
4. Every Meshy, Tripo, picture or API spend waits for the user's yes on the price, also when the user is away. (from 0026)
5. A generated special-place model gets a place study first (rooms around, lore, exits and leaves), an adviser reviews the prompt, the user approves the price, and `tools/gem_spec.py check` runs at install. (from 0026)
6. No credits are kept per model. The price of kits and sets is of some interest. (from 0152)

**After installing**

7. An installed model that stands in no room is reported, as a prompt to look, and does not block a landing. (from 0152) In the release set 0254 is stricter: an unreached released file fails unless reserved.

**Where sources live**

8. Raw Meshy, Tripo and picture sources, rejects, shortlists, split models and any file over 95 MB live in `keep/` beside the checkouts; nothing there is deleted. The store gets only what a catalogue names, never a push of whole raw folders. (from 0024)
9. `keep/` stays on the test machine and the user backs it up; it is not copied to the edit machine, whose sessions work from the catalogue and the store. (from 0024, 0153)

## Why
Regenerating costs credits for work already done. (0058) Scaled models looked wrong in place more often than they saved work. (0111) Raw sources grew the store's history past its limit. (0024)

## Consequences
- Model requests are rows in docs/model-requests.md; the process is docs/current/model-process.md. (0026)
- One rewrite of the store's history was deferred by the user; ask again first. (0024)

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0024 | 8, 9, Consequences | "Until both machines hold keep/": 0153, no second copy. |
| 0026 | 3, 4, 5, Consequences | Nothing. |
| 0058 | 1 | "Ready, usable after a fit, or new": 0111. The count of about 540: a figure of its day. |
| 0111 | 2 | Nothing. |
| 0152 | 6, 7 | Nothing; limited for the release set by 0254. |
| 0153 | 9 | The size of 11 GB: a figure of its day. |
