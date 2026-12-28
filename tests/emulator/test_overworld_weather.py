"""Overworld weather (engine/overworld/weather.asm): listed maps get weather,
with particles in reserved OAM entries, a tinted BG and a weather OBJ palette;
the weather carries into wild battles for 5 turns."""

import unittest

from harness import MAPSTATUS_HANDLE, ROOT, Game, const_values, first_warp, map_table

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
WEATHER_FADE_ACTIVE = 1 << 2  # wWeatherFlags
WEATHER_REROLL_SECONDS = 600
WEATHER_FADE_STEPS = 15
WEATHER_FADE_FRAMES = WEATHER_FADE_STEPS * 4
NUM_BG_FADE_PALS = 8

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

    # Ten-minute reroll

    def reroll_seconds(self):
        return int.from_bytes(self.game.read("wWeatherRerollSeconds", 2), "little")

    def set_reroll_seconds(self, seconds):
        self.game.write("wWeatherRerollSeconds", seconds.to_bytes(2, "little"))

    def test_reroll_countdown(self):
        g = self.game
        self.go("Route43")
        start = self.reroll_seconds()
        self.assertGreater(start, WEATHER_REROLL_SECONDS - 10, "timer not restarted on arrival")
        g.tick(60 * 5)
        self.assertIn(start - self.reroll_seconds(), range(4, 7), "timer does not count seconds")

    def test_reroll_kept_across_building_visit(self):
        g = self.game
        self.go("Route43")
        self.set_reroll_seconds(300)
        self.go("Route43Gate")
        self.assertEqual(g.read("wFieldWeather")[0], WEATHER["WEATHER_NONE"])
        self.go("Route43")
        self.assertEqual(g.read("wFieldWeather")[0], WEATHER["WEATHER_RAIN"])
        self.assertLess(self.reroll_seconds(), 300, "a building visit rerolled the weather")

    def force_reroll(self, name, weather_before):
        """Change a map's weather, let the timer run out; return the palette
        colors seen while the reroll fades."""
        g = self.game
        self.go(name)
        self.addCleanup(self.restart)  # don't leave the forced weather to other tests
        g.write("wFieldWeather", bytes([weather_before]))
        g.write("wGroupWeather", bytes([weather_before]))
        g.write("wTimeOfDayPal", b"\xff")  # reload the map palettes with that tint
        g.tick(120)
        self.set_reroll_seconds(0)
        g.tick(1)
        self.assertGreater(self.reroll_seconds(), 0, "reroll did not happen")
        return self.watch_fade()

    def test_reroll_starts_weather(self):
        g = self.game
        seen = self.force_reroll("Route43", WEATHER["WEATHER_NONE"])
        self.assertEqual(g.read("wFieldWeather")[0], WEATHER["WEATHER_RAIN"])
        self.assertGreater(self.reroll_seconds(), WEATHER_REROLL_SECONDS - 10)
        self.assertGreater(len(seen), 2, "no fade into the rain tint")
        g.tick(60)
        self.assertTrue(self.weather_oam(), "no particles after the reroll")

    def test_reroll_clears_unlisted_map(self):
        g = self.game
        seen = self.force_reroll("Route30", WEATHER["WEATHER_RAIN"])
        self.assertEqual(g.read("wFieldWeather")[0], WEATHER["WEATHER_NONE"])
        self.assertGreater(len(seen), 2, "no fade out of the rain tint")
        g.tick(60)
        self.assertFalse(self.weather_oam(), "particles after the weather cleared")

    # Map connection fades

    def bg_pals(self, label):
        return self.game.read(label, NUM_BG_FADE_PALS * 8)

    def watch_fade(self):
        """Wait for a weather fade to end; return the BG colors it showed."""
        g = self.game
        seen = []
        for _ in range(WEATHER_FADE_FRAMES + 30):
            if not g.read("wWeatherFlags")[0] & WEATHER_FADE_ACTIVE:
                break
            pals = self.bg_pals("wBGPals2")
            if not seen or seen[-1] != pals:
                seen.append(pals)
            g.tick(1)
        else:
            self.fail("weather fade did not end")
        self.assertEqual(self.bg_pals("wBGPals2"), self.bg_pals("wBGPals1"),
                         "fade did not end on the new map's palettes")
        return seen

    def cross(self, start, x, direction, target):
        """Walk from start's edge column x across its connection to target.
        Return (palettes before, colors seen during the crossing)."""
        g = self.game
        group, number = self.table[target]
        for y in range(1, 18):
            if not g.wait_idle(60) and not g.settle():
                self.restart()
            g.warp(*self.table[start], x, y)
            if not g.settle():
                continue
            before = self.bg_pals("wBGPals2")
            seen = []
            fade = False
            g.gb.button_press(direction)
            for _ in range(90):
                g.tick(1)
                if g.on_map(group, number):
                    break
            g.gb.button_release(direction)
            if not g.on_map(group, number):
                continue
            # The new map's number is set early in the connection's map setup;
            # the fade starts at its end.
            for _ in range(30):
                fade = bool(g.read("wWeatherFlags")[0] & WEATHER_FADE_ACTIVE)
                if fade:
                    break
                g.tick(1)
            self.assertEqual(g.read("wMapStatus")[0], MAPSTATUS_HANDLE)
            if fade:
                self.assertEqual(g.read("wWeatherFadeStartPalettes", NUM_BG_FADE_PALS * 8),
                                 before, "fade does not start from the shown palettes")
                self.assertEqual(g.read("wOBPals2", 64), g.read("wOBPals1", 64),
                                 "OBJ palettes should not fade")
                seen = self.watch_fade()
            return before, seen
        self.fail(f"could not walk from {start} to {target}")

    def test_connection_fade_to_clear(self):
        g = self.game
        before, seen = self.cross("MahoganyTown", 0, "left", "Route42")
        self.assertEqual(g.read("wFieldWeather")[0], WEATHER["WEATHER_NONE"])
        self.assertGreater(len(seen), 4, "snow tint did not fade out over several frames")
        after = self.bg_pals("wBGPals2")
        # Each shown frame lies between the snowy start and the clear end.
        for pals in seen[1:-1]:
            self.assertNotIn(pals, (before, after))
        g.tick(60)
        self.assertFalse(self.weather_oam(), "snow particles on Route 42")

    def test_connection_same_tint_no_fade(self):
        g = self.game
        before, seen = self.cross("MahoganyTown", 19, "right", "Route44")
        self.assertEqual(g.read("wFieldWeather")[0], WEATHER["WEATHER_HAIL"])
        self.assertEqual(seen, [], "faded between two snowy maps")
        self.assertEqual(self.bg_pals("wBGPals2"), self.bg_pals("wBGPals1"))

    def wild_battle(self, name):
        """Start a wild battle on a map; return the battle weather and its turns."""
        self.go(name)
        g = self.game
        g.ensure_party()  # a battle needs a Pokemon to send out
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
