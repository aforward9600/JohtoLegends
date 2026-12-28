"""Small PyBoy harness for Johto Legends emulator tests.

Run under WSL with a Python that has PyBoy, for example:
    /tmp/venv/bin/python -m unittest discover -s tests/emulator -v

The tests start from a save. JL_SAVE names it (default: johtolegendsv0.1.sav in the
repository root, which must be in the current format). JL_ROM names the ROM
(default: johtolegendsv0.1.gbc). Saves are read into memory and never written.
"""

import os
import re
from io import BytesIO
from pathlib import Path

from pyboy import PyBoy

ROOT = Path(__file__).resolve().parents[2]
ROM = Path(os.environ.get("JL_ROM", ROOT / "johtolegendsv0.1.gbc"))
SAVE = Path(os.environ.get("JL_SAVE", ROOT / "johtolegendsv0.1.sav"))

MAPSTATUS_ENTER = 1
MAPSTATUS_HANDLE = 2
MAPSETUP_WARP = 0xF1
GIVEPOKE, SCRIPT_END = 0x2D, 0x91  # script commands (macros/scripts/events.asm)


def const_values(path, names):
    """Values of `const` names in a constants file (const_def blocks only)."""
    values = {}
    value = 0
    for line in Path(path).read_text().splitlines():
        line = line.split(";")[0].strip()
        m = re.match(r"const_def(?:\s+(\S+))?", line)
        if m:
            value = int(m.group(1).replace("$", "0x"), 0) if m.group(1) else 0
            continue
        m = re.match(r"const\s+(\w+)", line)
        if m:
            if m.group(1) in names:
                values[m.group(1)] = value
            value += 1
    return values


SPAWN_N_A = 0xFF  # const_value = -1 in constants/map_data_constants.asm


def map_table():
    """{map name: (group, number)} from data/maps/maps.asm."""
    text = (ROOT / "data/maps/maps.asm").read_text()
    order = re.findall(r"dw (MapGroup_\w+)", text.split("MapGroup_Olivine:")[0])
    groups = {}
    current = None
    for line in text.splitlines():
        line = line.split(";")[0].strip()
        m = re.match(r"(MapGroup_\w+):", line)
        if m:
            current = m.group(1)
            groups[current] = []
            continue
        m = re.match(r"map (\w+),", line)
        if m and current:
            groups[current].append(m.group(1))
    table = {}
    for g, label in enumerate(order, 1):
        for n, name in enumerate(groups.get(label, []), 1):
            table[name] = (g, n)
    return table


def first_warp(name):
    """(x, y) of a map's first warp_event, or None."""
    path = ROOT / "maps" / f"{name}.asm"
    if not path.exists():
        return None
    m = re.search(r"^\s*warp_event\s+(-?\d+),\s*(-?\d+)", path.read_text(errors="replace"), re.M)
    return (int(m.group(1)), int(m.group(2))) if m else None


class Game:
    def __init__(self, rom=ROM, save=SAVE):
        self.rom = Path(rom)
        ram = Path(save).read_bytes()
        self.gb = PyBoy(BytesIO(self.rom.read_bytes()),
                        symbols=str(self.rom.with_suffix(".sym")),
                        ram_file=BytesIO(ram[:0x8000]),
                        window="null", cgb=True, log_level="ERROR")
        self.gb.set_emulation_speed(0)

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.gb.stop(save=False)

    def symbol(self, name):
        return self.gb.symbol_lookup(name)

    def read(self, name, length=1, offset=0):
        bank, address = self.symbol(name)
        address += offset
        if address >= 0xFF80 or address < 0xC000 and address >= 0x8000:
            return bytes(self.gb.memory[address:address + length])
        return bytes(self.gb.memory[bank, address:address + length])

    def write(self, name, data, offset=0):
        bank, address = self.symbol(name)
        address += offset
        if address >= 0xFF80:
            self.gb.memory[address:address + len(data)] = data
        else:
            self.gb.memory[bank, address:address + len(data)] = data

    def rom_bytes(self, bank, address, length):
        if address < 0x4000:
            return bytes(self.gb.memory[0, address:address + length])
        return bytes(self.gb.memory[bank, address:address + length])

    def vram(self, bank, address, length):
        return bytes(self.gb.memory[bank, address:address + length])

    def tick(self, frames=1):
        for _ in range(frames):
            self.gb.tick(1, False)

    def press(self, button, frames=4, settle=8):
        self.gb.button_press(button)
        self.tick(frames)
        self.gb.button_release(button)
        self.tick(settle)

    def idle(self):
        return (self.read("wMapStatus")[0] == MAPSTATUS_HANDLE
                and self.read("wScriptMode")[0] == 0)

    def continue_game(self, limit=6000):
        """Press through the title and Continue until the overworld runs.
        Once the map runs, only B is pressed, to close any text."""
        frame = 0
        while self.read("wMapStatus")[0] != MAPSTATUS_HANDLE:
            self.press("start" if (frame // 16) % 4 == 0 else "a", 4, 12)
            frame += 16
            if frame > limit:
                raise AssertionError("did not reach the overworld")
        for _ in range(40):
            self.tick(60)
            if self.idle():
                return
            self.press("b", 4, 12)
        raise AssertionError("the overworld did not become idle")

    def wait_idle(self, limit=1200):
        for _ in range(limit):
            if self.idle():
                return True
            self.tick(1)
        return False

    def on_map(self, group, number):
        return (self.read("wMapGroup")[0], self.read("wMapNumber")[0]) == (group, number)

    def settle(self):
        """Close text (a map's entry scene may have started one). Return True if idle."""
        for _ in range(20):
            if self.wait_idle(60):
                return True
            self.press("b", 4, 12)
        return False

    def warp_near(self, group, number, x, y):
        """Warp next to warp tile (x, y): spawning on it would warp again.
        Return True once on the map, its objects loaded."""
        for dy in (1, -1):
            self.warp(group, number, x, y + dy)
            if self.on_map(group, number) and self.read("wMapStatus")[0] == MAPSTATUS_HANDLE:
                return True
            if not self.settle():
                return False
        return False

    def warp(self, group, number, x, y):
        """Warp as Script_warp does, then wait for the new map to run."""
        assert self.wait_idle(), "overworld is not idle before the warp"
        self.write("wMapGroup", bytes([group]))
        self.write("wMapNumber", bytes([number]))
        self.write("wXCoord", bytes([x]))
        self.write("wYCoord", bytes([y]))
        self.write("wDefaultSpawnpoint", bytes([SPAWN_N_A]))
        self.write("hMapEntryMethod", bytes([MAPSETUP_WARP]))
        self.write("wMapStatus", bytes([MAPSTATUS_ENTER]))
        self.tick(4)
        ok = self.wait_idle(3000)
        self.tick(30)
        return ok

    def run_script(self, script):
        """Queue script bytes to run on the current map, as a map reentry script."""
        _, address = self.symbol("wUnusedMapBuffer")
        self.write("wUnusedMapBuffer", bytes(script))
        self.write("wMapReentryScriptQueueFlag", bytes([1, 0, address & 0xFF, address >> 8]))

    def ensure_party(self, species=None, level=10):
        """Give the player a Pokemon (Snorlax by default) if the save's party is
        empty, so tests that need one also run from an early save."""
        if self.read("wPartyCount")[0]:
            return
        if species is None:
            species = const_values(ROOT / "constants/pokemon_constants.asm",
                                   {"SNORLAX"})["SNORLAX"]
        self.run_script([GIVEPOKE, species & 0xFF, species >> 8, level, 0, 0, SCRIPT_END])
        for _ in range(300):
            self.tick(1)
            if self.read("wPartyCount")[0]:
                break
        assert self.read("wPartyCount")[0], "could not give a Pokemon"
        for _ in range(10):  # B through the text and "No" to the nickname question
            if self.idle():
                break
            self.press("b", 4, 30)
        assert self.wait_idle(), "the givepoke script did not finish"

    def screenshot(self, path):
        self.gb.tick(1, True)
        self.gb.screen.image.save(path)
