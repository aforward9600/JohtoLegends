"""Bug-Catching Contest: drop-off, Park Balls and contestant picks, the contest
map and its music, then the results warp (judging, prize, party return,
clean-up). Contestant names must use their own trainer class: judging once
looked the class up by the bank number farcall left in a (Elite Four)."""

import re
import unittest

from harness import ROOT, Game, const_values, first_warp, map_table

EVENTS = const_values(ROOT / "constants/event_flags.asm",
                      {f"EVENT_BUG_CATCHING_CONTESTANT_{i}{s}" for i in range(1, 11) for s in "AB"}
                      | {"EVENT_WARPED_FROM_ROUTE_35_NATIONAL_PARK_GATE"})
MUSIC = const_values(ROOT / "constants/music_constants.asm",
                     {"MUSIC_BUG_CATCHING_CONTEST", "MUSIC_BUG_CATCHING_CONTEST_RANKING"})
NUM_CONTESTANTS = 10
STATUSFLAGS2_BUG_CONTEST_TIMER = 1 << 2
DAILYFLAGS1_BUG_CONTEST = 1 << 1


def enum_order(path, pattern):
    return {m: i for i, m in enumerate(re.findall(pattern, (ROOT / path).read_text(), re.M))}


COMMANDS = enum_order("macros/scripts/events.asm", r"^\s*enum (\w+)_command")
SPECIALS = enum_order("data/special_pointers.asm", r"^\s*add_special (\w+)")
STD = enum_order("constants/std_constants.asm", r"^\s*enum (\w+)")


def special(name):
    n = SPECIALS[name]
    return [COMMANDS["special"], n & 0xFF, n >> 8]


def trainer_class_names():
    """{class constant: name} from constants/trainer_constants.asm and class_names.asm."""
    classes = re.findall(r"^\s*trainerclass (\w+)",
                         (ROOT / "constants/trainer_constants.asm").read_text(), re.M)
    names = re.findall(r'^\s*db "([^"@]*)@"',
                       (ROOT / "data/trainers/class_names.asm").read_text(), re.M)
    return {c: names[i - 1] for i, c in enumerate(classes) if i}


def contestant_classes():
    text = (ROOT / "data/events/bug_contest_winners.asm").read_text()
    return re.findall(r"^BugContestant_\w+:\n\s*db (\w+), \w+", text, re.M)


def decode(data):
    out = []
    for b in data:
        if b == 0x50:
            break
        if 0x80 <= b <= 0x99:
            out.append(chr(ord("A") + b - 0x80))
        elif 0xA0 <= b <= 0xB9:
            out.append(chr(ord("a") + b - 0xA0))
        elif b == 0x7F:
            out.append(" ")
        else:
            out.append(f"<{b:02x}>")
    return "".join(out)


class BugContest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.table = map_table()
        cls.game = Game()
        cls.game.continue_game()
        cls.game.ensure_party()

    @classmethod
    def tearDownClass(cls):
        cls.game.__exit__()

    def event(self, name):
        n = EVENTS[name]
        return bool(self.game.read("wEventFlags", 1, n >> 3)[0] & (1 << (n & 7)))

    def timer_on(self):
        return bool(self.game.read("wStatusFlags2")[0] & STATUSFLAGS2_BUG_CONTEST_TIMER)

    def script(self, script, frames=120):
        g = self.game
        self.assertTrue(g.wait_idle(), "overworld not idle")
        g.run_script(script + [COMMANDS["end"]])
        g.tick(frames)

    def go(self, name, coords=None):
        g = self.game
        x, y = coords or first_warp(name)
        self.assertTrue(g.warp_near(*self.table[name], x, y), f"{name} not reached")
        g.tick(60)

    def test_contest(self):
        g = self.game
        self.assertTrue(contestant_classes(), "contestant table not parsed")

        # Outside a contest the gate hides its contestants, whatever the save held.
        self.go("Route36NationalParkGate")
        self.assertFalse(self.timer_on())
        for i in range(1, NUM_CONTESTANTS + 1):
            self.assertTrue(self.event(f"EVENT_BUG_CATCHING_CONTESTANT_{i}B"), f"contestant {i}B shown")

        party = g.read("wPartyCount")[0]
        species = g.read("wPartySpecies", party)
        self.script(special("ContestDropOffMons") + special("GiveParkBalls")
                 + [COMMANDS["setflag"]] + list(const_values(ROOT / "constants/engine_flags.asm",
                                                             {"ENGINE_BUG_CONTEST_TIMER"})
                                                ["ENGINE_BUG_CONTEST_TIMER"].to_bytes(2, "little"))
                 + special("SelectRandomBugContestContestants"))
        self.assertTrue(g.wait_idle())
        self.assertEqual(g.read("wPartyCount")[0], 1, "party not masked to the lead mon")
        self.assertEqual(g.read("wParkBallsRemaining")[0], 20)
        self.assertTrue(self.timer_on())
        hidden = [i for i in range(1, NUM_CONTESTANTS + 1)
                  if self.event(f"EVENT_BUG_CATCHING_CONTESTANT_{i}A")]
        self.assertEqual(len(hidden), 5, "five contestants should sit the contest out")

        # The gate plays the ranking theme while the timer runs; the park, the contest theme.
        self.go("Route36NationalParkGate", (3, 6))
        self.assertEqual(g.read("wMapMusic")[0], MUSIC["MUSIC_BUG_CATCHING_CONTEST_RANKING"])
        # Entering with the timer on asks to finish early; No sends the player back in.
        for _ in range(60):
            if g.on_map(*self.table["NationalParkBugContest"]) and g.idle():
                break
            g.press("b", 4, 20)
        else:
            self.fail("the gate officer did not send the player back to the contest")
        self.assertTrue(self.timer_on())
        self.assertEqual(g.read("wMapMusic")[0], MUSIC["MUSIC_BUG_CATCHING_CONTEST"])

        # Catch a copy of the lead species at level 20.
        g.write("wTempEnemyMonSpecies", bytes([species[0]]))
        g.write("wCurPartyLevel", bytes([20]))
        bank, address = g.symbol("BugContest_SetCaughtContestMon.generatestats")
        self.script([COMMANDS["callasm"], bank, address & 0xFF, address >> 8])
        self.assertEqual(g.read("wContestMon")[0], species[0])

        # Time's up: warp to the gate, judge, give the prize, return the party.
        std = STD["bugcontestresultswarp"]
        g.run_script([COMMANDS["jumpstd"], std & 0xFF, std >> 8, COMMANDS["end"]])
        names = set()
        last = None
        for _ in range(4000):
            g.tick(1)
            name = g.read("wBugContestWinnerName", 23)
            if name != last:
                last = name
                names.add(decode(name))
            if g.idle() and not self.timer_on():
                break
            if g.gb.frame_count % 8 == 0:
                g.press("b", 4, 4)
        else:
            self.fail("results did not finish")
        self.assertTrue(g.wait_idle())
        self.assertTrue(g.on_map(*self.table["Route36NationalParkGate"]))

        player = decode(g.read("wPlayerName", 11))
        classes = trainer_class_names()
        expected = {classes[c] for c in contestant_classes()}
        # Names are sampled while LoadContestantName builds them, class first.
        winners = [n for n in names if n and n != player and not n.startswith("<")]
        self.assertTrue(winners, "no contestant names were judged")
        for name in winners:
            self.assertTrue(any(name.startswith(c) for c in expected), f"bad contestant name {name!r}")
        full = [n for n in winners if any(n.startswith(c + " ") and len(n) > len(c) + 1
                                          for c in expected)]
        self.assertTrue(full, f"no full contestant name among {sorted(winners)}")
        print("judged:", sorted(full))

        self.assertFalse(self.event("EVENT_WARPED_FROM_ROUTE_35_NATIONAL_PARK_GATE"))
        self.assertTrue(g.read("wDailyFlags1")[0] & DAILYFLAGS1_BUG_CONTEST)
        for i in range(1, NUM_CONTESTANTS + 1):
            self.assertTrue(self.event(f"EVENT_BUG_CATCHING_CONTESTANT_{i}A"))
        self.assertEqual(g.read("wContestMon")[0], 0, "caught mon was not kept")
        count = g.read("wPartyCount")[0]
        self.assertEqual(g.read("wPartySpecies", party), species, "party not restored")
        if party < 6:
            self.assertEqual(count, party + 1)
            self.assertEqual(g.read("wPartySpecies", 1, party)[0], species[0])
        else:
            self.assertEqual(count, party)

        # Leaving and coming back hides the contestants again.
        self.go("Route36NationalParkGate")
        for i in range(1, NUM_CONTESTANTS + 1):
            self.assertTrue(self.event(f"EVENT_BUG_CATCHING_CONTESTANT_{i}B"))


if __name__ == "__main__":
    unittest.main()
