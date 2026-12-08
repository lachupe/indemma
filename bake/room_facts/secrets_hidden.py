from __future__ import annotations

from bake.room_facts import presentation as p


class SecretsHidden:
    @staticmethod
    def asking(catalogue, ask):
        known = catalogue.discovery
        catalogue.discovery = SecretsHidden()
        try:
            return ask()
        finally:
            catalogue.discovery = known

    def secret_unknown(self, catalogue, rid, direction):
        return rid in catalogue.rooms and p.secret_door(catalogue.rooms[rid]["exits"].get(direction, {}))

    def exits(self, catalogue, rid):
        exits = catalogue.rooms[rid]["exits"]
        return {direction: entry for direction, entry in exits.items() if not self.secret_unknown(catalogue, rid, direction)}
