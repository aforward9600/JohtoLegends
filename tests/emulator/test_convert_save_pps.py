"""tools/convert_save.py moves the Call key items of a save from before the new
storage system to the PPS. JL_OLD_SAVE names such a save (default: the Crystal
save in the repository root); the emulator part is skipped without it."""

import os
import re
import sys
import tempfile
import unittest
from pathlib import Path

from harness import ROOT, ROM, Game, const_values

sys.path.insert(0, str(ROOT / "tools"))
import convert_save as c  # noqa: E402

OLD_SAVE = Path(os.environ.get("JL_OLD_SAVE", ROOT / "Pokemon - Crystal Version (UE) (V1.1) [C][!].sav"))
CALLS = ["PIDGEOT_CALL", "VOLTORB_CALL", "SCYTHER_CALL", "GOLEM_CALL",
         "MACHAMP_CALL", "SNUBBULLCALL", "LAPRAS_CALLA"]
ITEMS = const_values(ROOT / "constants/item_constants.asm", set(CALLS) | {"BICYCLE", "COIN_CASE"})


def symbols():
    table = {}
    for line in ROM.with_suffix(".sym").read_text().splitlines():
        m = re.match(r"([0-9a-f]+):([0-9a-f]+) (\w+)$", line)
        if m:
            table[m.group(3)] = int(m.group(2), 16)
    return table


def with_calls(save, key_items, registered):
    """A copy of save with these key items and Select item, its checksum fixed."""
    save = bytearray(save)
    save[c.NUM_KEY_ITEMS:c.NUM_KEY_ITEMS + len(key_items) + 2] = bytes([len(key_items)] + key_items + [0xff])
    save[c.WHICH_REGISTERED_ITEM] = 1 if registered else 0
    save[c.REGISTERED_ITEM] = registered
    save[c.SAVE_CHECKSUM:c.SAVE_CHECKSUM + 2] = c.checksum(save[slice(*c.SAVE_DATA)])
    return bytes(save)


class ConverterLayout(unittest.TestCase):
    def test_addresses_match_the_game(self):
        sym = symbols()
        for offset, name in ((c.NUM_KEY_ITEMS, "wNumKeyItems"), (c.POKEGEAR_FLAGS, "wPokegearFlags"),
                             (c.PPS_FLAGS, "wPPSFlags"), (c.REGISTERED_ITEM, "wRegisteredItem"),
                             (c.WHICH_REGISTERED_ITEM, "wWhichRegisteredItem")):
            self.assertEqual(offset, c.sram(1, sym["sPlayerData"]) + sym[name] - sym["wPlayerData"], name)
        self.assertEqual(c.sram(1, sym["sChecksum"]), c.SAVE_CHECKSUM)

    def test_calls_in_pps_order(self):
        self.assertEqual(c.PPS_CALLS, [ITEMS[name] for name in CALLS])
        rows = const_values(ROOT / "constants/wram_constants.asm",
                            {"PPS_PIDGEOT_CALL_F", "PPS_LAPRAS_CALLA_F", "POKEGEAR_PPS_CARD_F"})
        self.assertEqual(rows["PPS_LAPRAS_CALLA_F"] - rows["PPS_PIDGEOT_CALL_F"], len(CALLS) - 1)
        self.assertEqual(rows["POKEGEAR_PPS_CARD_F"], c.POKEGEAR_PPS_CARD_F)

    def test_move_calls(self):
        save = bytearray(0x8000)
        keys = [ITEMS["BICYCLE"], ITEMS["SCYTHER_CALL"], ITEMS["COIN_CASE"], ITEMS["LAPRAS_CALLA"]]
        save[c.NUM_KEY_ITEMS:c.NUM_KEY_ITEMS + 6] = bytes([4] + keys + [0xff])
        save[c.REGISTERED_ITEM] = ITEMS["SCYTHER_CALL"]
        save[c.WHICH_REGISTERED_ITEM] = 2
        save[c.POKEGEAR_FLAGS] = 1 << c.POKEGEAR_OBTAINED_F
        self.assertEqual(c.move_calls_to_pps(save), 2)
        self.assertEqual(save[c.NUM_KEY_ITEMS:c.NUM_KEY_ITEMS + 4],
                         bytes([2, ITEMS["BICYCLE"], ITEMS["COIN_CASE"], 0xff]))
        self.assertEqual(save[c.PPS_FLAGS], 1 << 2 | 1 << 6)  # Scyther and Lapras rows only
        self.assertEqual((save[c.WHICH_REGISTERED_ITEM], save[c.REGISTERED_ITEM]), (0, 0))
        self.assertEqual(save[c.POKEGEAR_FLAGS], 1 << c.POKEGEAR_OBTAINED_F | 1 << c.POKEGEAR_PPS_CARD_F)

    def test_keeps_other_registered_item_and_no_pokegear(self):
        save = bytearray(0x8000)
        save[c.NUM_KEY_ITEMS:c.NUM_KEY_ITEMS + 3] = bytes([1, ITEMS["BICYCLE"], 0xff])
        save[c.REGISTERED_ITEM] = ITEMS["BICYCLE"]
        save[c.WHICH_REGISTERED_ITEM] = 1
        self.assertEqual(c.move_calls_to_pps(save), 0)
        self.assertEqual(save[c.REGISTERED_ITEM], ITEMS["BICYCLE"])
        self.assertEqual((save[c.PPS_FLAGS], save[c.POKEGEAR_FLAGS]), (0, 0))

    def test_damaged_key_items(self):
        save = bytearray(0x8000)
        save[c.NUM_KEY_ITEMS:c.NUM_KEY_ITEMS + 3] = bytes([2, ITEMS["BICYCLE"], 0xff])
        with self.assertRaises(c.ConversionError):
            c.move_calls_to_pps(save)


@unittest.skipUnless(OLD_SAVE.exists(), "no save from before the new storage system")
class ConvertedSaveInGame(unittest.TestCase):
    def test_converted_calls_are_in_the_pps(self):
        old = with_calls(OLD_SAVE.read_bytes(),
                         [ITEMS["GOLEM_CALL"], ITEMS["BICYCLE"], ITEMS["PIDGEOT_CALL"]],
                         ITEMS["GOLEM_CALL"])
        new, _, calls = c.convert(old)
        self.assertEqual(calls, 2)
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "converted.sav"
            path.write_bytes(new)
            with Game(save=path) as g:
                g.continue_game()
                self.assertEqual(g.read("wPPSFlags")[0], 1 << 0 | 1 << 3)
                self.assertEqual(g.read("wNumKeyItems", 3), bytes([1, ITEMS["BICYCLE"], 0xff]))
                self.assertEqual(g.read("wRegisteredItem")[0], 0)


if __name__ == "__main__":
    unittest.main()
