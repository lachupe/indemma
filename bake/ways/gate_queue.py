"""Select only the side rows reached by changed gates and the gates reached by changed side rows."""
import json

from bake.shared import manifest
from bake.ways import way_pieces, way_records
from bake.ways.gate_pieces import BY, KIND


def outside_rooms(row):
    if row.get("drawer") == "way_object":
        for face in (row.get("faces") or {}).values():
            yield str(face.get("room"))


def candidates(sockets):
    for socket in sockets:
        enclosure = socket.get("enclosure") if isinstance(socket, dict) else None
        if isinstance(enclosure, dict):
            for gate in enclosure.get("gates") or ():
                yield [str(gate.get("room", "")), socket.get("space"), enclosure.get("kind")]


def step(store, sockets, say=print):
    rules = [manifest.code_sha(module) for module in (__file__, way_records.__file__)]
    gates = list(candidates(sockets))
    with store.tx() as tx:
        if tx.step(way_pieces.BY)["code"] is None:
            raise way_records.NoWayBake("way gates require the way bake")
        state = tx.step(BY)
        previous = json.loads(state["code"]) if state["code"] else {}
        full = previous.get("rules") != rules or tx.seqs([KIND])[KIND] > state["seen"]
        tx.refresh_index(way_pieces.SIDE, outside_rooms, rebuild=full)
        old = previous.get("gates", [])
        if full:
            selected = set(tx.keys(KIND))
        else:
            selected = {key for _, key in tx.changed([way_pieces.SIDE], state["seen"])}
        if full or old != gates:
            selected.update(tx.readers(way_pieces.SIDE, {gate[0] for gate in old + gates}))
        rows = {key: row for key in selected if (row := tx.get(way_pieces.SIDE, key)) is not None}
        gated = way_records.gated_rows({"sides": {"rows": rows}}, sockets)
        for key in sorted(selected):
            if key in gated:
                tx.put(KIND, key, gated[key], BY)
            elif tx.get(KIND, key) is not None:
                tx.remove(KIND, key, BY)
        tx.set_step(BY, json.dumps({"rules": rules, "gates": gates}))
        moved = dict(tx.puts)
    say("way gates: %d sides checked, %d changed, %d the same, %d removed" % (
        len(selected), moved["changed"], moved["same"], moved["removed"]))
    return len(gated)
