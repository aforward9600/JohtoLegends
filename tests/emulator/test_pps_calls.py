"""Each PPS Call used from the Pokégear where its field move works: the card
closes, the start menu closes, and the move's script runs."""

import re
import unittest

from harness import ROOT, Game, const_values, map_table

ROWS = const_values(ROOT / "constants/wram_constants.asm",
                    {"PPS_PIDGEOT_CALL_F", "PPS_VOLTORB_CALL_F", "PPS_SCYTHER_CALL_F", "PPS_GOLEM_CALL_F",
                     "PPS_MACHAMP_CALL_F", "PPS_SNUBBULLCALL_F", "PPS_LAPRAS_CALLA_F",
                     "POKEGEAR_PPS_CARD_F", "STATUSFLAGS_FLASH_F", "BIKEFLAGS_STRENGTH_ACTIVE_F"})
STARTMENUITEM_POKEGEAR = const_values(ROOT / "engine/menus/start_menu.asm",
                                      {"STARTMENUITEM_POKEGEAR"})["STARTMENUITEM_POKEGEAR"]
POKEGEAR_OBTAINED_F = 7  # constants/wram_constants.asm
PLAYER_NORMAL, PLAYER_SURF = 0, 4  # constants/wram_constants.asm
COLL_FLOOR, COLL_CUT_TREE, COLL_HEADBUTT_TREE, COLL_WATER = 0x00, 0x12, 0x15, 0x29
STEPS = {(0, -1): "up", (0, 1): "down", (-1, 0): "left", (1, 0): "right"}
MAPS = map_table()


def map_events(name):
    """Coordinates of a map's warps, coord events and objects, and its rocks."""
    text = (ROOT / "maps" / f"{name}.asm").read_text(errors="replace")
    busy = {(int(x), int(y)) for x, y in
            re.findall(r"^\s*(?:warp|coord|object|bg)_event\s+(-?\d+),\s*(-?\d+)", text, re.M)}
    rocks = [(int(x), int(y)) for x, y in
             re.findall(r"^\s*object_event\s+(\d+),\s*(\d+),\s*SPRITE_ROCK,\s*SPRITEMOVEDATA_SMASHABLE_ROCK",
                        text, re.M)]
    return busy, rocks


class FieldCalls(unittest.TestCase):
    def setUp(self):
        self.game = Game()
        self.game.continue_game()
        self.game.ensure_party()
        self.game.write("wPPSFlags", b"\x00")  # no field prompts while getting into place

    def tearDown(self):
        self.game.__exit__()

    # map helpers

    def warp_to(self, name):
        group, number = MAPS[name]
        busy, _ = map_events(name)
        x, y = next(iter(sorted(busy)))
        self.assertTrue(self.game.warp_near(group, number, x, y), f"could not warp to {name}")

    def collision(self, x, y):
        g = self.game
        width = g.read("wMapWidth")[0]
        block = g.read("wOverworldMapBlocks", 1, (y // 2 + 3) * (width + 6) + x // 2 + 3)[0]
        bank = g.read("wTilesetCollisionBank")[0]
        address = int.from_bytes(g.read("wTilesetCollisionAddress", 2), "little")
        return g.rom_bytes(bank, address + block * 4 + (y % 2) * 2 + x % 2, 1)[0]

    def block_at(self, x, y):
        g = self.game
        width = g.read("wMapWidth")[0]
        return g.read("wOverworldMapBlocks", 1, (y // 2 + 3) * (width + 6) + x // 2 + 3)[0]

    def spots(self, name, targets):
        """(stand, step) pairs: floor tiles next to a target, free of events."""
        g = self.game
        busy, _ = map_events(name)
        width, height = g.read("wMapWidth")[0] * 2, g.read("wMapHeight")[0] * 2
        for tx, ty in targets:
            for (dx, dy) in STEPS:
                x, y = tx - dx, ty - dy
                if (0 < x < width - 1 and 0 < y < height - 1 and (x, y) not in busy
                        and self.collision(x, y) == COLL_FLOOR):
                    yield (x, y), (dx, dy)

    def tiles(self, collision):
        g = self.game
        width, height = g.read("wMapWidth")[0] * 2, g.read("wMapHeight")[0] * 2
        return [(x, y) for y in range(height) for x in range(width) if self.collision(x, y) == collision]

    def stand_facing(self, name, spots):
        """Stand on the first spot that works, facing its target. Return the target."""
        g = self.game
        group, number = MAPS[name]
        for (x, y), (dx, dy) in spots:
            if not g.warp(group, number, x, y) or not g.settle():
                continue
            if (g.read("wXCoord")[0], g.read("wYCoord")[0]) != (x, y):
                continue
            g.press(STEPS[(dx, dy)], 2, 20)  # the target blocks the way: only turn
            if (g.read("wXCoord")[0], g.read("wYCoord")[0]) == (x, y) and g.idle():
                return x + dx, y + dy
        self.fail(f"no place on {name} to use the move")

    # PPS helpers

    def use_call(self, row):
        """Open the PPS with every Call, pick row, press A. Return wPackUsedItem."""
        g = self.game
        flags = g.read("wPokegearFlags")[0] | 1 << ROWS["POKEGEAR_PPS_CARD_F"] | 1 << POKEGEAR_OBTAINED_F
        g.write("wPokegearFlags", bytes([flags]))
        g.write("wPPSFlags", b"\x7f")
        self.assertTrue(g.wait_idle(), "the overworld is not idle")
        g.press("start", 4, 30)
        items = g.read("wMenuItemsList", 16)
        target = list(items[1:1 + items[0]]).index(STARTMENUITEM_POKEGEAR) + 1
        cursor = g.read("wMenuCursorY")[0]
        for _ in range(abs(target - cursor)):
            g.press("down" if target > cursor else "up", 4, 10)
        g.press("a", 4, 120)
        for _ in range(row):
            g.press("down", 4, 20)
        self.assertEqual(g.read("wPokegearPhoneScrollPosition")[0]
                         + g.read("wPokegearPhoneCursorPosition")[0], row)
        g.press("a", 4, 2)
        for _ in range(120):
            used = g.read("wPackUsedItem")[0]
            if used or g.read("wScriptRunning")[0]:
                break
            g.tick(1)
        return used

    def finish_script(self, limit=40):
        """Press B through the move's text until the overworld is idle."""
        g = self.game
        for _ in range(limit):
            g.tick(30)
            if g.idle():
                return
            g.press("b", 4, 10)
        self.fail("the field move's script did not finish")

    def hook(self, symbol):
        """Return a list that gets an entry when the routine runs."""
        calls = []
        bank, address = self.game.symbol(symbol)
        self.game.gb.hook_register(bank, address, lambda context: context.append(1), calls)
        return calls

    # tests

    def test_flash_lights_a_dark_cave(self):
        g = self.game
        self.warp_to("DarkCaveVioletEntrance")
        status = g.read("wStatusFlags")[0] & ~(1 << ROWS["STATUSFLAGS_FLASH_F"])
        g.write("wStatusFlags", bytes([status]))
        self.assertEqual(self.use_call(ROWS["PPS_VOLTORB_CALL_F"]), 1)
        self.finish_script()
        self.assertTrue(g.read("wStatusFlags")[0] & 1 << ROWS["STATUSFLAGS_FLASH_F"], "Flash is not on")

    def test_cut_a_tree(self):
        g = self.game
        self.warp_to("IlexForest")
        x, y = self.stand_facing("IlexForest", self.spots("IlexForest", self.tiles(COLL_CUT_TREE)))
        block = self.block_at(x, y)
        self.assertEqual(self.use_call(ROWS["PPS_SCYTHER_CALL_F"]), 1)
        self.finish_script()
        self.assertNotEqual(self.block_at(x, y), block, "the tree was not cut")
        self.assertNotEqual(self.collision(x, y), COLL_CUT_TREE)

    def test_strength(self):
        g = self.game
        g.write("wBikeFlags", bytes([g.read("wBikeFlags")[0] & ~(1 << ROWS["BIKEFLAGS_STRENGTH_ACTIVE_F"])]))
        self.assertEqual(self.use_call(ROWS["PPS_MACHAMP_CALL_F"]), 1)
        self.finish_script()
        self.assertTrue(g.read("wBikeFlags")[0] & 1 << ROWS["BIKEFLAGS_STRENGTH_ACTIVE_F"], "Strength is not on")

    def test_headbutt_a_tree(self):
        self.warp_to("Route29")
        self.stand_facing("Route29", self.spots("Route29", self.tiles(COLL_HEADBUTT_TREE)))
        shaken = self.hook("ShakeHeadbuttTree")
        self.assertEqual(self.use_call(ROWS["PPS_SNUBBULLCALL_F"]), 1)
        for _ in range(60):
            if shaken:
                break
            self.game.press("b", 4, 10)  # through "did a Headbutt!"
        self.assertTrue(shaken, "the tree was not headbutted")

    def test_rock_smash(self):
        busy, rocks = map_events("CianwoodCity")
        self.assertTrue(rocks)
        self.warp_to("CianwoodCity")
        spots = [((rx - dx, ry - dy), (dx, dy)) for rx, ry in rocks for dx, dy in STEPS
                 if (rx - dx, ry - dy) not in busy and self.collision(rx - dx, ry - dy) == COLL_FLOOR]
        self.stand_facing("CianwoodCity", spots)
        smashed = self.hook("RockMonEncounter")  # runs after the rock disappears
        self.assertEqual(self.use_call(ROWS["PPS_GOLEM_CALL_F"]), 1)
        for _ in range(80):
            if smashed:
                break
            self.game.press("b", 4, 10)  # through "used Rock Smash!"
        self.assertTrue(smashed, "the rock was not smashed")

    def test_fly(self):
        g = self.game
        self.warp_to("CherrygroveCity")
        flown = self.hook("FlyFromAnim")
        self.assertEqual(self.use_call(ROWS["PPS_PIDGEOT_CALL_F"]), 0)  # the Fly map is open
        g.press("b", 4, 120)  # cancel: back on the PPS card
        self.assertEqual(g.read("wPokegearCard")[0], 0)
        self.assertEqual(g.read("wPokegearPhoneCursorPosition")[0], ROWS["PPS_PIDGEOT_CALL_F"])
        self.assertFalse(flown)
        g.press("a", 4, 150)  # the Fly map again
        g.press("a", 4, 30)  # fly to the town it shows first
        self.assertEqual(g.read("wPackUsedItem")[0], 1)
        for _ in range(60):
            if flown:
                break
            g.tick(10)
        self.assertTrue(flown, "did not fly")
        self.finish_script()

    def test_surf(self):
        g = self.game
        self.warp_to("CherrygroveCity")
        self.stand_facing("CherrygroveCity", self.spots("CherrygroveCity", self.tiles(COLL_WATER)))
        self.assertEqual(g.read("wPlayerState")[0], PLAYER_NORMAL)
        self.assertEqual(self.use_call(ROWS["PPS_LAPRAS_CALLA_F"]), 1)
        self.finish_script()
        self.assertEqual(g.read("wPlayerState")[0], PLAYER_SURF)


if __name__ == "__main__":
    unittest.main()
