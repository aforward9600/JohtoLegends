"""A near call, jp or jr into another ROMX bank runs whatever sits at that
address in the caller's bank (InitEnemyTrainer's `call IsGymLeader` hung
gym leader battles). Floating sections move when ROM is freed, so check
every such jump against the built ROM's symbols.

Needs no emulator: reads the source and JL_ROM's .sym file.
"""

import re
import unittest
from collections import defaultdict

from harness import ROM, ROOT

GLOBAL = re.compile(r"^([A-Za-z_]\w*):{1,2}")
JUMP = re.compile(r"^\s+(call|jp|jr)\s+(?:n?[zc],\s*)?([A-Za-z_]\w*)\s*$")


def symbols():
    """{name: {(bank, address), ...}}; names can repeat across banks."""
    table = defaultdict(set)
    for line in ROM.with_suffix(".sym").read_text().splitlines():
        line = line.split(";")[0].strip()
        if not line:
            continue
        where, name = line.split(" ", 1)
        bank, address = where.split(":")
        table[name].add((int(bank, 16), int(address, 16)))
    return table


def romx(entries):
    return {bank for bank, address in entries if 0x4000 <= address < 0x8000}


class BankCallTest(unittest.TestCase):
    def test_no_near_jump_crosses_romx_banks(self):
        table = symbols()
        bad = []
        for path in sorted(ROOT.glob("**/*.asm")):
            if "rgbds" in path.parts:
                continue
            caller = None
            for number, line in enumerate(path.read_text(errors="replace").splitlines(), 1):
                line = line.split(";")[0]
                m = GLOBAL.match(line)
                if m:
                    caller = m.group(1)
                    continue
                m = JUMP.match(line)
                if not m or caller not in table:
                    continue
                target = m.group(2)
                if target not in table:
                    continue
                own, dest = romx(table[caller]), romx(table[target])
                if own and dest and not own & dest:
                    bad.append(f"{path.relative_to(ROOT)}:{number}: {caller} "
                               f"{m.group(1)} {target} (banks {sorted(own)} -> {sorted(dest)})")
        self.assertEqual(bad, [], "use farcall/farjp:\n" + "\n".join(bad))


if __name__ == "__main__":
    unittest.main()
