#!/usr/bin/env python3
from __future__ import annotations

import hashlib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.room_tiles import export, kinds, packed, produce  # noqa: E402
from bake.shared import code_ran, manifest  # noqa: E402
from bake.shared.store import Store  # noqa: E402


def main(folder, rows=None):
    store = Store(os.path.join(folder, "pieces.sqlite"))
    try:
        stamp = kinds.code_stamp()
        seen = set()
        produce.take_chunks(store, folder, kinds.code_key(stamp), seen, code_ran.data_state(manifest.step_data(produce.STEP)))
        produce.sweep(store, seen)
        with open(os.path.join(folder, "shard_0.dial")) as handle:
            dial = handle.read().strip()
        with store.tx() as tx:
            tx.put(kinds.FILE, "code", stamp, produce.STEP)
            tx.put(kinds.FILE, "dial", dial, produce.STEP)
            if rows:
                tx.put(kinds.FILE, "order", produce.read_order(folder), produce.STEP)
                with open(rows, "rb") as source:
                    tx.put(kinds.FILE, "rooms", hashlib.sha256(source.read()).hexdigest(), produce.STEP)
        packed.run(store)
        export.run(store, folder)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
