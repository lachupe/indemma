from __future__ import annotations

import os

from bake.inputs.spaces import found_part
from bake.shared import found_layer
from bake.shared import paths as store_paths

ROOT = store_paths.ROOT


def load_spaces(root=ROOT):
    """Every space: the found layer's, a hand space's fields over it (layout_hand.json), of the tree at `root`."""
    found = found_part(os.path.join(root, found_layer.REL))['spaces']
    hand = store_paths.read_json(os.path.join(root, 'data', 'overlays', 'layout_hand.json'))['spaces']
    out = {k: dict(v) for k, v in found.items()}
    for k, v in hand.items():
        if v.get('state') == 'rejected':      # a hand turned the rules' space down (its rooms are another place's)
            out.pop(k, None)
            continue
        merged = dict(out.get(k, {}))
        merged.update(v)
        merged['origin'] = 'hand' if k not in found else 'found+hand'
        out[k] = merged
    gone = {k: (found.get(k) or {}).get('parent', '') for k, v in hand.items() if v.get('state') == 'rejected'}
    for v in out.values():          # a rejected parent hands its children to its own parent
        seen = set()
        while v.get('parent') in gone and v['parent'] not in seen:
            seen.add(v['parent'])
            v['parent'] = gone[v['parent']]
    return out
