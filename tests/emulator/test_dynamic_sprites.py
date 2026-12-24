"""Dynamic overworld sprites: every object struct loads its own sprite into its
own VRAM slot (see GetSpriteVTile), on every map, indoors and outdoors."""

import os
import unittest

from harness import ROOT, Game, first_warp, map_table

OBJECT_STRUCT_LENGTH = 40
NUM_OBJECT_STRUCTS = 13
OBJECT_SPRITE = 0
OBJECT_MAP_OBJECT_INDEX = 1
OBJECT_SPRITE_TILE = 2

SPRITEDATA_LENGTH = 6
STILL_SPRITE = 3
SPRITE_POKEMON = 0x9F
SPRITE_VARS = 0xF0

FIRST_VRAM0_OBJECT_STRUCT = 10
SLOT_TILES = 24

# JL_MAPS=all checks every map with a warp; the default is a spread of them.
DEFAULT_MAPS = [
    "NewBarkTown", "Route29", "CherrygroveCity", "VioletCity", "Route32",
    "AzaleaTown", "GoldenrodCity", "EcruteakCity", "OlivineCity", "CianwoodCity",
    "MahoganyTown", "LakeOfRage", "BlackthornCity", "Route34", "Route35",
    "NationalPark", "RuinsOfAlphOutside", "PalletTown", "ViridianCity",
    "CeruleanCity", "VermilionCity", "CeladonCity", "SaffronCity", "FuchsiaCity",
    "GoldenrodDeptStore1F", "ElmsLab", "PlayersHouse1F", "VioletGym",
    "EcruteakPokecenter1F", "GoldenrodGameCorner",
]


def slot(index):
    if index < FIRST_VRAM0_OBJECT_STRUCT:
        return 1, index * SLOT_TILES // 4
    return 0, 0x40 + (index - FIRST_VRAM0_OBJECT_STRUCT) * SLOT_TILES // 4


class DynamicSprites(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.game = None
        cls.restart()
        cls.table = map_table()

    @classmethod
    def restart(cls):
        if cls.game:
            cls.game.__exit__()
        cls.game = Game()
        cls.game.continue_game()

    @classmethod
    def tearDownClass(cls):
        cls.game.__exit__()

    def resolve(self, sprite):
        g = self.game
        while sprite >= SPRITE_VARS:
            sprite = g.read("wVariableSprites", 1, sprite - SPRITE_VARS)[0] or 1
        return sprite

    def check_objects(self, where):
        g = self.game
        checked = 0
        for i in range(NUM_OBJECT_STRUCTS):
            struct = g.read("wObjectStructs", OBJECT_STRUCT_LENGTH, i * OBJECT_STRUCT_LENGTH)
            sprite = struct[OBJECT_SPRITE]
            if not sprite or struct[OBJECT_MAP_OBJECT_INDEX] == 0xFF:
                continue
            bank, unit = slot(i)
            self.assertEqual(struct[OBJECT_SPRITE_TILE], unit,
                             f"{where}: object struct {i} tile")
            sprite = self.resolve(sprite)
            if sprite >= SPRITE_POKEMON:
                continue  # a Pokémon icon, loaded by LoadOverworldMonIcon
            sbank, saddr = g.symbol("OverworldSprites")
            entry = g.rom_bytes(sbank, saddr + (sprite - 1) * SPRITEDATA_LENGTH, SPRITEDATA_LENGTH)
            gfx = entry[0] | entry[1] << 8
            size = ((entry[2] << 4) | (entry[2] >> 4)) & 0xFF
            gfx_bank, kind = entry[3], entry[4]
            dest = 0x8000 + (unit * 4 % 0x100) * 16
            want = g.rom_bytes(gfx_bank, gfx, size * 16)
            self.assertEqual(g.vram(bank, dest, size * 16), want,
                             f"{where}: object struct {i} sprite ${sprite:02x} graphics")
            if kind != STILL_SPRITE:
                want = g.rom_bytes(gfx_bank, gfx + size * 16, size * 16)
                self.assertEqual(g.vram(bank, dest + 12 * 16, size * 16), want,
                                 f"{where}: object struct {i} sprite ${sprite:02x} walking frames")
            checked += 1
        return checked

    def test_continue(self):
        self.check_objects("after Continue")

    def test_maps(self):
        names = list(self.table) if os.environ.get("JL_MAPS") == "all" else DEFAULT_MAPS
        shots = os.environ.get("JL_SHOTS")
        total = 0
        unreached = []
        for name in names:
            warp = first_warp(name)
            if name not in self.table or warp is None:
                continue
            with self.subTest(map=name):
                if not self.game.wait_idle(60) and not self.game.settle():
                    self.restart()  # an entry scene is still running
                if not self.game.warp_near(*self.table[name], *warp):
                    unreached.append(name)
                    continue
                total += self.check_objects(name)
                # Let objects wander on and off screen, then check again.
                self.game.tick(240)
                total += self.check_objects(f"{name} later")
                if shots:
                    self.game.screenshot(os.path.join(shots, f"{name}.png"))
        if unreached:
            print(f"\nnot reached ({len(unreached)}): {' '.join(unreached)}")
        self.assertGreater(total, 0)
        self.assertLess(len(unreached), len(names) // 10, "too many maps not reached")


if __name__ == "__main__":
    unittest.main()
