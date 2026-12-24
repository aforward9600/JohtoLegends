"""Dynamic overworld object palettes (engine/gfx/dynamic_pals.asm): each object
struct asks for a palette (OBJECT_PAL_INDEX), which is loaded into an OBJ
palette that the object then uses."""

import os
import re
import unittest

from harness import ROOT, Game, const_values, first_warp, map_table
from test_dynamic_sprites import DEFAULT_MAPS

OBJECT_STRUCT_LENGTH = 40
NUM_OBJECT_STRUCTS = 13
OBJECT_SPRITE = 0x00
OBJECT_MAP_OBJECT_INDEX = 0x01
OBJECT_PALETTE = 0x06
OBJECT_PAL_INDEX = 0x21
MAP_OBJECT_LENGTH = 16
MAPOBJECT_SPRITE = 1
MAPOBJECT_PALETTE = 6

NUM_OBJ_PALS = 8
NUM_OW_TIME_OF_DAY_PALS = 16
FIRST_COPY_BG_PAL = 16
PAL_LENGTH = 8
DARKNESS_COLOR0 = bytes([0x21, 0x08])  # RGB 01,01,02
OW_WEATHER_OFF = 1 << 6  # wOptions2
# WEATHER_* (wFieldWeather) -> WEATHER_TINT_*: rain, sun, sandstorm, hail (snow)
FIELD_WEATHER_TINTS = {1: 1, 2: 4, 3: 3, 4: 2}
WEATHER_FADING = 1 << 2 | 1 << 4 | 1 << 5  # wWeatherFlags: fade, lightning fade/hold

SPRITEDATA_LENGTH = 6
SPRITEDATA_PALETTE = 5
SPRITE_POKEMON = 0x9F
SPRITE_VARS = 0xF0

PAL_OW = const_values(ROOT / "constants/sprite_data_constants.asm",
                      {f"PAL_OW_{c}" for c in (
                          "RED", "BLUE", "GREEN", "BROWN", "PINK", "SILVER", "TREE", "ROCK",
                          "PURPLE", "GRAY", "TEAL", "YELLOW", "ORANGE", "AZURE", "WHITE",
                          "BLACK")})
TILESET_UNDERGROUND = const_values(ROOT / "constants/tileset_constants.asm",
                                   {"TILESET_UNDERGROUND"})["TILESET_UNDERGROUND"]


def source_colors(name):
    """The color argument of each object_event of a map, as a byte."""
    text = (ROOT / "maps" / f"{name}.asm").read_text(errors="replace")
    colors = []
    for line in re.findall(r"^\s*object_event\s+(.*)$", text, re.M):
        color = line.split(";")[0].split(",")[8].strip()
        if color == "0":
            colors.append(0)
        else:
            m = re.fullmatch(r"PAL_NPC_(\w+)", color)
            colors.append(PAL_OW[f"PAL_OW_{m.group(1)}"] + 1 if m else None)
    return colors


class DynamicPals(unittest.TestCase):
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
        while sprite >= SPRITE_VARS:
            sprite = self.game.read("wVariableSprites", 1, sprite - SPRITE_VARS)[0] or 1
        return sprite

    def table_pal(self, label, index):
        bank, address = self.game.symbol(label)
        return self.game.rom_bytes(bank, address + index * PAL_LENGTH, PAL_LENGTH)

    def weather_tint(self, colors):
        """colors as weather tints them (engine/overworld/weather.asm)."""
        g = self.game
        if g.read("wOptions2")[0] & OW_WEATHER_OFF:
            return colors
        tint = FIELD_WEATHER_TINTS.get(g.read("wFieldWeather")[0], 0)
        if not tint:
            return colors
        row = (tint - 1) * 4 + (g.read("wTimeOfDayPal")[0] & 3)
        bank, address = g.symbol("WeatherTintTables")
        table = g.rom_bytes(bank, address + row * 128, 96)
        out = bytearray()
        for n in range(0, len(colors), 2):
            c = colors[n] | colors[n + 1] << 8
            r, gr, b = (table[(c >> shift & 31) + 32 * i]
                        for i, shift in enumerate((0, 5, 10)))
            c = r | gr << 5 | b << 10
            out += bytes([c & 0xFF, c >> 8])
        return bytes(out)

    def expected_colors(self, pal, loaded):
        """The colors palette pal should have, given the colors it was loaded with."""
        g = self.game
        if pal >= FIRST_COPY_BG_PAL:
            return g.read("wBGPals1", PAL_LENGTH, (pal - FIRST_COPY_BG_PAL) * PAL_LENGTH)
        if self.weather_tint(DARKNESS_COLOR0) == loaded[:2] and pal != PAL_OW["PAL_OW_SILVER"]:
            return self.weather_tint(self.table_pal("DarknessObjPals", pal))
        if g.read("wMapTileset")[0] == TILESET_UNDERGROUND:
            return self.weather_tint(self.table_pal("UndergroundObjPals", pal))
        time = g.read("wTimeOfDayPal")[0] & 3
        return self.weather_tint(
            self.table_pal("MapObjectPals", time * NUM_OW_TIME_OF_DAY_PALS + pal))

    def default_pal(self, sprite):
        bank, address = self.game.symbol("OverworldSprites")
        entry = self.game.rom_bytes(bank, address + (sprite - 1) * SPRITEDATA_LENGTH,
                                    SPRITEDATA_LENGTH)
        return entry[SPRITEDATA_PALETTE] + 1

    def check_objects(self, where):
        g = self.game
        # Rain lightning and weather fades change the applied palettes for a while.
        for _ in range(600):
            if not g.read("wWeatherFlags")[0] & WEATHER_FADING:
                break
            g.tick(1)
        else:
            self.fail(f"{where}: weather fade or lightning did not end")
        loaded = g.read("wLoadedObjPals", NUM_OBJ_PALS)
        structs = [g.read("wObjectStructs", OBJECT_STRUCT_LENGTH, i * OBJECT_STRUCT_LENGTH)
                   for i in range(NUM_OBJECT_STRUCTS)]
        structs = [(i, s) for i, s in enumerate(structs) if s[OBJECT_SPRITE]]
        shared = len({s[OBJECT_PAL_INDEX] for _, s in structs}) > NUM_OBJ_PALS
        # A scene may have faded the screen out (each OBJ palette one color).
        applied = g.read("wOBPals2", NUM_OBJ_PALS * PAL_LENGTH)
        faded = all(len({applied[n:n + 2] for n in range(p, p + PAL_LENGTH, 2)}) == 1
                    for p in range(0, len(applied), PAL_LENGTH))
        checked = 0
        for i, s in structs:
            what = f"{where}: object struct {i}"
            pal = s[OBJECT_PAL_INDEX]
            self.assertNotEqual(pal, 0, f"{what} has no palette")
            pal -= 1
            obj_pal = s[OBJECT_PALETTE] & 7
            if not shared:
                self.assertEqual(loaded[obj_pal], pal, f"{what} OBJ palette {obj_pal}")
            colors = g.read("wOBPals1", PAL_LENGTH, obj_pal * PAL_LENGTH)
            if not faded:
                self.assertEqual(g.read("wOBPals2", PAL_LENGTH, obj_pal * PAL_LENGTH), colors,
                                 f"{what} OBJ palette {obj_pal} is not applied")
            if not shared:
                self.assertEqual(colors, self.expected_colors(pal, colors),
                                 f"{what} palette {pal} colors")

            index = s[OBJECT_MAP_OBJECT_INDEX]
            if index == 0xFF:
                continue  # a temporary object, like an emote
            if index == 0:
                self.assertIn(pal, (PAL_OW["PAL_OW_BLUE"], PAL_OW["PAL_OW_RED"]),
                              f"{what}: player palette")
                continue
            mo = g.read("wMapObjects", MAP_OBJECT_LENGTH, index * MAP_OBJECT_LENGTH)
            color = mo[MAPOBJECT_PALETTE]
            if color in (0, 0xFF):
                sprite = self.resolve(mo[MAPOBJECT_SPRITE])
                if sprite >= SPRITE_POKEMON or color == 0xFF:
                    continue  # mon icons; old saves keep the color elsewhere
                self.assertEqual(pal, self.default_pal(sprite) - 1, f"{what} default palette")
            else:
                self.assertEqual(pal, color - 1, f"{what} map object color")
            checked += 1
        return checked

    def check_map_data(self, name):
        colors = source_colors(name)
        for n, color in enumerate(colors, 1):
            if color is None:
                continue
            got = self.game.read("wMapObjects", 1, n * MAP_OBJECT_LENGTH + MAPOBJECT_PALETTE)[0]
            self.assertEqual(got, color, f"{name}: object_event {n} color")

    def test_continue(self):
        # The save predates the palette index, so this also checks old saves.
        self.check_objects("after Continue")

    def test_maps(self):
        maps = os.environ.get("JL_MAPS")  # all, or names separated by commas
        names = (list(self.table) if maps == "all" else maps.split(",") if maps
                 else DEFAULT_MAPS)
        names = names + ["CeladonDeptStore3F", "UnionCave1F", "DarkCaveVioletEntrance",
                         "OlivineGym1F"]
        total = 0
        unreached = []
        for name in names:
            warp = first_warp(name)
            if name not in self.table or warp is None:
                continue
            with self.subTest(map=name):
                if not self.game.wait_idle(60) and not self.game.settle():
                    self.restart()
                if not self.game.warp_near(*self.table[name], *warp):
                    unreached.append(name)
                    continue
                self.check_map_data(name)
                total += self.check_objects(name)
                self.game.tick(240)
                total += self.check_objects(f"{name} later")
        if unreached:
            print(f"\nnot reached ({len(unreached)}): {' '.join(unreached)}")
        self.assertGreater(total, 0)
        self.assertLessEqual(len(unreached), len(names) // 10, "too many maps not reached")


if __name__ == "__main__":
    unittest.main()
