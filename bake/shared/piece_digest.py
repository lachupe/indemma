import hashlib
import json

import numpy as np

from bake.shared.store import canon

DIGEST = 20


def feed(h, part):
    """One part of an object's input into the hash `h`: an array by dtype, shape and bytes; bytes as they are; a list, tuple or dict part
    by part (keys sorted as strings); anything else by canon()."""
    if isinstance(part, np.ndarray):
        h.update(b"a%s%s" % (part.dtype.str.encode(), repr(part.shape).encode()))
        h.update(np.ascontiguousarray(part).data)
    elif isinstance(part, (bytes, bytearray, memoryview)):
        h.update(b"b%d:" % len(part))
        h.update(part)
    elif part is None:
        h.update(b"n")
    elif isinstance(part, (list, tuple)):
        h.update(b"l%d:" % len(part))
        for p in part:
            feed(h, p)
    elif isinstance(part, dict):
        h.update(b"d%d:" % len(part))
        for k in sorted(part, key=str):
            feed(h, str(k))
            feed(h, part[k])
    elif isinstance(part, np.generic):
        feed(h, np.asarray(part))
    else:
        data = canon(part)
        h.update(b"j%d:" % len(data))
        h.update(data)


def digest(*parts):
    h = hashlib.sha256()
    for p in parts:
        feed(h, p)
    return h.digest()[:DIGEST]


def _plain_json(o):
    if isinstance(o, np.ndarray):
        return {"__ndarray__": [o.dtype.str, list(o.shape), hashlib.sha256(np.ascontiguousarray(o).data).hexdigest()]}
    if isinstance(o, np.generic):
        return o.item()
    if isinstance(o, (set, frozenset)):
        return {"__set__": sorted(o, key=repr)}
    raise TypeError("no content digest for %s" % type(o).__name__)


def content_digest(value):
    """The digest of a value's content: JSON with sorted keys (an array by dtype, shape and the sha256 of its bytes, a set sorted). A
    pickle's bytes are no such digest: they follow which objects are shared, so equal inputs of two stages pickled apart."""
    return hashlib.sha256(json.dumps(value, sort_keys=True, default=_plain_json, separators=(",", ":")).encode("utf-8")).digest()[:DIGEST]
