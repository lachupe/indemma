from __future__ import annotations

from bake.room_rules.room_facts import presentation as p


class SecretsHidden:
    @staticmethod
    def asking(catalogue, ask):
        kept = catalogue.discovery
        catalogue.discovery = SecretsHidden()
        try:
            return ask()
        finally:
            catalogue.discovery = kept

    @staticmethod
    def known(catalogue, ask):
        hidden = catalogue.discovery
        catalogue.discovery = None
        try:
            return ask()
        finally:
            catalogue.discovery = hidden

    def way_unknown(self, catalogue, rid, direction):
        return rid in catalogue.rooms and p.secret_door(catalogue.rooms[rid]["exits"].get(direction, {}))

    def exits(self, catalogue, rid):
        exits = catalogue.rooms[rid]["exits"]
        return {direction: entry for direction, entry in exits.items() if not self.way_unknown(catalogue, rid, direction)}
