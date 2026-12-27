import re

from bake.props.amounts import norm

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
        if isinstance(f, list) and len(f) > 1:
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


def same_words(a, b, run=SHARED_RUN):
    ours, theirs = quote_of(a).split(), quote_of(b).split()
    runs = {tuple(theirs[i:i + run]) for i in range(len(theirs) - run + 1)}
    return contains(a, b) or any(tuple(ours[i:i + run]) in runs for i in range(len(ours) - run + 1))


def one_label(kind, quote, here_kind, here_quote):
    return kind == here_kind and quote_of(quote) == quote_of(here_quote)


def reworded(kind, quote, here_kind, here_quote):
    return kind == here_kind and same_words(quote, here_quote)


def relabelled(kind, quote, here_kind, here_quote):
    return same_words(quote, here_quote, RELABELLED_RUN)


PASSES = ((one_label, True), (one_label, False), (reworded, True), (reworded, False), (relabelled, True), (relabelled, False))


def answers_for(reading, answers):
    now = asked_of(reading)
    left = {iid: said for iid, said in answers.items() if said.get('asked')}
    out = {}
    for fits, own_place in PASSES:
        for iid, here in now.items():
            if iid in out:
                continue
            found = [other for other in left if (other == iid or not own_place) and family(other) == family(iid)
                     and fits(*left[other]['asked'], *here)]
            if found and (fits is one_label or own_place or len(found) == 1):
                out[iid] = left.pop(found[0])
    return out
