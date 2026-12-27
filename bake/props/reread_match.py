from bake.props.amounts import norm
from bake.props.registry import EXTRA_ROWS, ROW_CATEGORIES

SHARED_RUN = 2
RELABELLED_RUN = 3


def quote_of(words):
    return norm(words) if isinstance(words, str) else ''


def asked_of(reading):
    out = {}
    for n, p in enumerate(reading.get('props') or []):
        if isinstance(p, dict):
            out['p%d' % n] = [str(p.get('kind', '')), str(p.get('e', ''))]
    for n, f in enumerate(reading.get('features') or []):
        if isinstance(f, list) and len(f) > 1 and (f[0] in ROW_CATEGORIES or (f[0], f[1]) in EXTRA_ROWS):
            out['f%d' % n] = ['%s.%s' % (f[0], f[1]), str(f[4]) if len(f) > 4 else '']
    for side, e in (reading.get('exits') or {}).items():
        if isinstance(e, dict) and isinstance(e.get('kind'), list) and e['kind']:
            out['x:' + side] = [str(e['kind'][0]), str(e['kind'][2]) if len(e['kind']) > 2 else '']
    return out


def family(iid):
    return iid if iid.startswith('x:') else iid[0]


def contains(a, b):
    short, long = sorted((quote_of(a), quote_of(b)), key=len)
    return bool(short) and ' %s ' % short in ' %s ' % long


def shared_run(a, b):
    ours, theirs = quote_of(a).split(), quote_of(b).split()
    for run in range(min(len(ours), len(theirs)), 0, -1):
        runs = {tuple(theirs[i:i + run]) for i in range(len(theirs) - run + 1)}
        if any(tuple(ours[i:i + run]) in runs for i in range(len(ours) - run + 1)):
            return run
    return 0


def closeness(asked, here, own_place):
    """How well an answer asked about `asked` ([kind, quote]) fits the item `here`, the greater the closer; None where it
    does not. The same label wants the same words or two of them in a row, another label three."""
    (kind, quote), (here_kind, here_quote) = asked, here
    label, exact = kind == here_kind, quote_of(quote) == quote_of(here_quote)
    run = shared_run(quote, here_quote)
    if label and exact:
        tier = 3
    elif label and (run >= SHARED_RUN or contains(quote, here_quote)):
        tier = 2
    elif run >= RELABELLED_RUN or contains(quote, here_quote):
        tier = 1
    else:
        return None
    return tier, exact, kind.split('.')[0] == here_kind.split('.')[0], run, own_place


def still_named(answers, taken, words, refused=()):
    """[(item id, answer)]: the confirmed answers no item took, and none `refused` as rivals, whose quote the room's
    `words` (norm()ed) still hold."""
    used = {id(answer) for answer in taken.values()}
    return [(iid, answer) for iid, answer in answers.items()
            if id(answer) not in used and iid not in refused and not iid.startswith('x:') and answer.get('asked')
            and answer.get('verdict') == 'right' and quote_of(answer['asked'][1])
            and ' %s ' % quote_of(answer['asked'][1]) in ' %s ' % words]


def answers_for(reading, answers, refused=None):
    """{item id of `reading`: answer}: each answer goes to the one item it fits best and each item takes its best answer.
    Where two answers of different kinds fit an item equally well, it takes neither, and both ids go into `refused`."""
    now = asked_of(reading)
    said = {iid: answer for iid, answer in answers.items() if answer.get('asked')}
    fits = []
    for order, (iid, here) in enumerate(now.items()):
        for other, answer in said.items():
            if family(other) != family(iid):
                continue
            score = closeness(answer['asked'], here, other == iid)
            if score:
                fits.append((score, -order, iid, other))
    fits.sort(key=lambda fit: fit[:2], reverse=True)
    out, used, unsure = {}, set(), set()
    for score, _, iid, other in fits:
        if iid in out or iid in unsure or other in used:
            continue
        rivals = {name for rival, _, item, name in fits
                  if rival == score and item == iid and name not in used and said[name].get('kind') != said[other].get('kind')}
        if rivals:
            unsure.add(iid)
            if refused is not None:
                refused.update(rivals | {other})
            continue
        out[iid] = said[other]
        used.add(other)
    return out
