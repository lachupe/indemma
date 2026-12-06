from __future__ import annotations

from bake.edges import exits
from bake.room_facts.catalogue import Catalogue

SCHEMA = 1


class Step:
    def __init__(self, catalogue):
        self.catalogue = catalogue

    @classmethod
    def of_seed(cls, map_folder):
        return cls(Catalogue.read(map_folder))


def table(map_folder):
    step = Step.of_seed(map_folder)
    return {"schema": SCHEMA, "rooms": len(step.catalogue.rooms), "exit_doors": exits.exit_doors(step), "unplaced": exits.unplaced(step)}
