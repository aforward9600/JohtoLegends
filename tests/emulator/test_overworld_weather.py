"""Overworld weather (engine/overworld/weather.asm): listed maps get weather,
with particles in reserved OAM entries, a tinted BG and a weather OBJ palette;
the weather carries into wild battles for 5 turns."""

import unittest

from harness import ROOT, Game, const_values, first_warp, map_table

WEATHER = const_values(ROOT / "constants/battle_constants.asm",
                       {"WEATHER_NONE", "WEATHER_RAIN", "WEATHER_HAIL"})
SPECIES = const_values(ROOT / "constants/pokemon_constants.asm", {"RATTATA"})
WEATHER_CHERRY_BLOSSOMS = 0x10
MAP_WEATHER_BATTLE_TURNS = 5

MAP_WEATHER = {
    "Route43": WEATHER["WEATHER_RAIN"],
    "LakeOfRage": WEATHER["WEATHER_RAIN"],
    "CherrygroveCity": WEATHER_CHERRY_BLOSSOMS,
    "Route44": WEATHER["WEATHER_HAIL"],
    "MahoganyTown": WEATHER["WEATHER_HAIL"],
}
CLEAR_MAPS = ["Route30", "VioletCity", "CherrygroveMart", "MahoganyMart1F"]

WEATHER_TILES = (0x6D, 0x6E)
NUM_OAM = 40
NUM_WEATHER_OAM = 16
NUM_OBJ_PALS = 8
OBJECT_STRUCT_LENGTH = 40
NUM_OBJECT_STRUCTS = 13
OBJECT_SPRITE = 0x00
OBJECT_PALETTE = 0x06
OW_WEATHER_OFF = 1 << 6

LOADWILDMON, STARTBATTLE, RELOADMAPAFTERBATTLE, END = 0x5D, 0x5F, 0x60, 0x91


class OverworldWeather(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.table = map_table()
        cls.game = None
        cls.restart()

    @classmethod
    def restart(cls):
        if cls.game:
            cls.game.__exit__()
        cls.game = Game()
        cls.game.continue_game()
        cls.set_weather_option(True)

    @classmethod
    def tearDownClass(cls):
        cls.game.__exit__()

    @classmethod
    def set_weather_option(cls, on):
        options = cls.game.read("wOptions2")[0]
        options = options & ~OW_WEATHER_OFF if on else options | OW_WEATHER_OFF
        cls.game.write("wOptions2", bytes([options]))

    def go(self, name):
        g = self.game
        if not g.wait_idle(60) and not g.settle():
            self.restart()
        self.assertTrue(g.warp_near(*self.table[name], *first_warp(name)), f"{name} not reached")
        g.tick(120)

    def weather_oam(self):
        g = self.game
        slot = g.read("wWeatherPalSlot")[0]
        oam = g.read("wVirtualOAM", NUM_OAM * 4)
        return [oam[i:i + 4] for i in range(0, len(oam), 4)
                if oam[i + 2] in WEATHER_TILES and oam[i + 3] & 7 == slot and oam[i] < 160]

    def test_map_weather(self):
        for name, weather in MAP_WEATHER.items():
            with self.subTest(map=name):
                self.go(name)
                g = self.game
                self.assertEqual(g.read("wFieldWeather")[0], weather)
                slot = g.read("wWeatherPalSlot")[0]
                self.assertLess(slot, NUM_OBJ_PALS, "no weather OBJ palette")
                self.assertEqual(g.read("wLoadedObjPals", 1, slot)[0], 0xFF,
                                 "weather palette slot is not reserved")
                for i in range(NUM_OBJECT_STRUCTS):
                    s = g.read("wObjectStructs", OBJECT_STRUCT_LENGTH, i * OBJECT_STRUCT_LENGTH)
                    if s[OBJECT_SPRITE]:
                        self.assertNotEqual(s[OBJECT_PALETTE] & 7, slot,
                                            f"object struct {i} uses the weather palette")
                particles = self.weather_oam()
                self.assertTrue(particles, "no weather particles in OAM")
                oam = g.read("wVirtualOAM", NUM_OAM * 4)
                first_weather = (NUM_OAM - NUM_WEATHER_OAM) * 4
                for i in range(0, first_weather, 4):
                    entry = oam[i:i + 4]
                    self.assertFalse(entry[2] in WEATHER_TILES and entry[3] & 7 == slot
                                     and entry[0] < 160,
                                     f"weather particle in object OAM entry {i // 4}")

    def test_clear_maps(self):
        for name in CLEAR_MAPS:
            with self.subTest(map=name):
                self.go(name)
                self.assertEqual(self.game.read("wFieldWeather")[0], WEATHER["WEATHER_NONE"])
                self.assertFalse(self.weather_oam(), "weather particles on a clear map")

    def test_weather_option(self):
        g = self.game
        try:
            self.go("Route43")
            tinted = g.read("wBGPals1", 7 * 8)
            self.set_weather_option(False)
            self.go("Route43")
            plain = g.read("wBGPals1", 7 * 8)
            self.assertNotEqual(tinted, plain, "rain does not tint the BG palettes")
            self.assertFalse(self.weather_oam(), "particles with Weather Effects off")
            g.tick(60)
            self.assertFalse(self.weather_oam(), "particles with Weather Effects off")
            self.set_weather_option(True)
            g.tick(60)
            self.assertTrue(self.weather_oam(), "particles do not come back when turned on")
        finally:
            self.set_weather_option(True)

    def wild_battle(self, name):
        """Start a wild battle on a map; return the battle weather and its turns."""
        self.go(name)
        g = self.game
        species = SPECIES["RATTATA"]
        script = bytes([LOADWILDMON, species & 0xFF, species >> 8, 2,
                        STARTBATTLE, RELOADMAPAFTERBATTLE, END])
        bank, address = g.symbol("wUnusedMapBuffer")
        g.write("wUnusedMapBuffer", script)
        g.write("wMapReentryScriptQueueFlag", bytes([1, 0, address & 0xFF, address >> 8]))
        for _ in range(200):
            g.tick(1)
            if g.read("wBattleMode")[0]:
                break
        self.assertTrue(g.read("wBattleMode")[0], "battle did not start")
        for _ in range(150):
            g.press("b", 4, 8)
            if g.read("wBattleWeather")[0]:
                break
        result = g.read("wBattleWeather")[0], g.read("wWeatherCount")[0]
        self.assertTrue(g.read("wBattleMode")[0], "battle ended early")
        self.restart()
        return result

    def test_battle_weather(self):
        for name, weather in (("Route43", WEATHER["WEATHER_RAIN"]),
                              ("Route44", WEATHER["WEATHER_HAIL"])):
            with self.subTest(map=name):
                self.assertEqual(self.wild_battle(name), (weather, MAP_WEATHER_BATTLE_TURNS))
        with self.subTest(map="CherrygroveCity"):
            self.assertEqual(self.wild_battle("CherrygroveCity")[0], WEATHER["WEATHER_NONE"])


if __name__ == "__main__":
    unittest.main()
