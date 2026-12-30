"""Map script sections float, so the linker may put any two maps in different
banks. A map's scripts, events and text are read with near pointers in the
map's own bank, so a map that uses a label from another map's file must be
linked into the same bank as that map (data/maps/scripts.asm groups them).

Needs no emulator: reads the source and JL_ROM's .sym file.
"""

import re
import unittest
from collections import defaultdict

from harness import ROM, ROOT

LABEL = re.compile(r"^([A-Za-z_]\w*):")
IDENT = re.compile(r"(?<![\w.$%])[A-Za-z_]\w*")


def code_of(line):
    """The line without its comment or string contents."""
    out, quoted = [], False
    for ch in line:
        if ch == '"':
            quoted = not quoted
        elif ch == ";" and not quoted:
            break
        out.append(" " if quoted else ch)
    return "".join(out)


def symbol_banks():
    banks = defaultdict(set)
    for line in ROM.with_suffix(".sym").read_text().splitlines():
        line = line.split(";")[0].strip()
        if line:
            where, name = line.split(" ", 1)
            banks[name].add(int(where.split(":")[0], 16))
    return banks


def map_files():
    text = (ROOT / "data/maps/scripts.asm").read_text()
    return re.findall(r'^INCLUDE "([^"]+)"', text, re.M)


class MapSectionTest(unittest.TestCase):
    def test_maps_that_share_labels_share_a_bank(self):
        files = map_files()
        self.assertGreater(len(files), 500)
        banks = symbol_banks()
        defs, own = {}, {}
        for path in files:
            labels = [m.group(1) for line in (ROOT / path).read_text(errors="replace").splitlines()
                      if (m := LABEL.match(line))]
            for name in labels:
                defs.setdefault(name, path)
            # a name can also be defined outside the maps (AirBalloonText): skip those
            linked = [banks[name] for name in labels if len(banks.get(name, ())) == 1]
            self.assertTrue(linked, f"{path}: no labels in the .sym file")
            own[path] = set.union(*linked)
            self.assertEqual(len(own[path]), 1, f"{path} is split across banks {own[path]}")
        bad, checked = [], 0
        for path in files:
            for number, line in enumerate((ROOT / path).read_text(errors="replace").splitlines(), 1):
                for name in IDENT.findall(code_of(line)):
                    other = defs.get(name)
                    if other and other != path:
                        checked += 1
                        if own[path] != own[other]:
                            bad.append(f"{path}:{number}: {name} from {other} "
                                       f"(banks {sorted(own[path])} -> {sorted(own[other])})")
        self.assertGreater(checked, 10)
        self.assertEqual(bad, [], "group these maps in one section:\n" + "\n".join(bad))


if __name__ == "__main__":
    unittest.main()
