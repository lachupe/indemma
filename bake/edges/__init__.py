from __future__ import annotations

from bake.edges import accents, exits, kinds, records
from bake.room_facts.catalogue import SIDES, Catalogue
from bake.room_facts.layout import Layout
from bake.room_facts.overlay import Overlay
from bake.room_facts.people import People
from bake.room_facts.world import World
from bake.sides import boundary

SCHEMA = 1


class Step(World):
    @classmethod
    def of_seed(cls, map_folder, layout):
        catalogue = Catalogue.read(map_folder)
        step = cls(catalogue, Overlay.load(catalogue), People.read(catalogue), Layout(layout["rooms"], bool(layout.get("paths_drawn", True))))
        step.prepare()
        return step

    def decide(self, edge, own):
        edge["discovery"] = {}
        if edge["dir_a"] in SIDES:
            edge["closure_a"] = accents.closure(self, edge["a"], SIDES.index(edge["dir_a"]))
            edge["closure_b"] = accents.closure(self, edge["b"], SIDES.index(edge["dir_b"]))

    def decide_void(self, edge):
        vertical = edge["dir_a"] not in SIDES
        if not vertical:
            edge["closure_a"] = accents.closure(self, edge["a"], SIDES.index(edge["dir_a"]))
        edge["class_pair"] = "%s>/%s" % (kinds.group(self.catalogue.field(edge["a"], "terrain", "")), edge["passage"])
        edge["kind"], edge["kind_by"] = kinds.kind_from(vertical=vertical, void=True)

    def decide_closed(self, edge):
        side = SIDES.index(edge["dir_a"])
        edge["closure_a"] = accents.closure(self, edge["a"], side)
        if edge["b"]:
            edge["closure_b"] = accents.closure(self, edge["b"], SIDES.index(edge["dir_b"]))
        far = kinds.group(self.catalogue.field(edge["b"], "terrain", "")) if edge["b"] else ""
        edge["class_pair"] = "%s>%s/none" % (kinds.group(self.catalogue.field(edge["a"], "terrain", "")), far)
        hand = "none" if boundary.hand_none(self, edge["a"], side, self.layout.beside(edge["a"], side)) else ""
        edge["kind"], edge["kind_by"] = kinds.kind_from(hand=hand)


def table(map_folder, layout):
    step = Step.of_seed(map_folder, layout)
    made = records.Records(step).sides()
    return {"schema": SCHEMA, "rooms": len(step.catalogue.rooms), "edges": [records.compact(edge) for edge in made],
            "exit_doors": exits.exit_doors(step), "unplaced": exits.unplaced(step)}
