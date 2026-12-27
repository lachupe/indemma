import re

from bake.props.amounts import norm

SHARED_RUN = 2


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


def same_words(a, b):
    a, b = quote_of(a).split(), quote_of(b).split()
    runs = {tuple(b[i:i + SHARED_RUN]) for i in range(len(b) - SHARED_RUN + 1)}
    if any(tuple(a[i:i + SHARED_RUN]) in runs for i in range(len(a) - SHARED_RUN + 1)):
        return True
    short, long = sorted((a, b), key=len)
    return bool(short) and ' %s ' % ' '.join(short) in ' %s ' % ' '.join(long)


def answers_for(reading, answers):
    now = asked_of(reading)
    left = {iid: said for iid, said in answers.items() if said.get('asked')}
    out = {}

    def fits(iid, other, exact):
        kind, quote = left[other]['asked']
        here_kind, here_quote = now[iid]
        if family(other) != family(iid) or kind != here_kind:
            return False
        return quote_of(quote) == quote_of(here_quote) if exact else same_words(quote, here_quote)

    for exact in (True, False):
        for own_place in (True, False):
            for iid in now:
                if iid in out:
                    continue
                found = [other for other in left if (other == iid or not own_place) and fits(iid, other, exact)]
                if found and (exact or own_place or len(found) == 1):
                    out[iid] = left.pop(found[0])
    return out
