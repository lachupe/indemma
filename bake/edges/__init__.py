from __future__ import annotations

from bake.edges import exits, records
from bake.room_facts.catalogue import Catalogue
from bake.room_facts.layout import Layout
from bake.room_facts.overlay import Overlay
from bake.room_facts.people import People
from bake.room_facts.world import World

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

    def decide_void(self, edge):
        pass

    def decide_closed(self, edge):
        pass


def table(map_folder, layout):
    step = Step.of_seed(map_folder, layout)
    made = records.Records(step).sides()
    return {"schema": SCHEMA, "rooms": len(step.catalogue.rooms), "edges": [records.compact(edge) for edge in made],
            "exit_doors": exits.exit_doors(step), "unplaced": exits.unplaced(step)}
