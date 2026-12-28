"""Paldean Tauros forms: ApplyMonForm maps the CAUGHT_FORM bits to the form's
species index, and the callers that used to decode the bits by hand (base
data, pics, icons) still pick the right form.

Calls the routines directly from the overworld, returning to a `jr @` loop in
ROM0, and restores the emulator state after each call.
"""

import unittest
from io import BytesIO

from harness import ROOT, Game, const_values

MONS = const_values(ROOT / "constants/pokemon_constants.asm",
                    {"TAUROS", "TAUROS_P", "TAUROS_P_FIRE", "TAUROS_P_WATER", "UNOWN"})
TYPES = const_values(ROOT / "constants/type_constants.asm", {"FIGHTING", "FIRE", "WATER"})

FORM_1, FORM_2 = 0b1000, 0b0100  # CAUGHT_FORM_1_MASK (fire), CAUGHT_FORM_2_MASK (water)
NOISE = 0b11110011  # caught time, gender, shiny and padding bits: must be ignored

# form byte -> (expected index, (type 1, type 2))
FORMS = {
    0: ("TAUROS_P", ("FIGHTING", "FIGHTING")),
    FORM_2: ("TAUROS_P_WATER", ("FIGHTING", "WATER")),
    FORM_1: ("TAUROS_P_FIRE", ("FIGHTING", "FIRE")),
    FORM_1 | FORM_2: ("TAUROS_P_FIRE", ("FIGHTING", "FIRE")),  # as before: fire wins
}


class TaurosFormTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.game = Game()
        cls.game.continue_game()
        rom = cls.game.rom.read_bytes()
        cls.spin = next(i for i in range(0x150, 0x4000)
                        if rom[i] == 0x18 and rom[i + 1] == 0xFE)
        state = BytesIO()
        cls.game.gb.save_state(state)
        cls.state = state.getvalue()

    @classmethod
    def tearDownClass(cls):
        cls.game.__exit__()

    def setUp(self):
        self.game.gb.load_state(BytesIO(self.state))

    def call(self, name, a=0, bc=0, de=0, hl=0, wram_bank=None, frames=30):
        """Run routine `name` (switching to its ROM bank) until it returns."""
        gb = self.game.gb
        bank, address = self.game.symbol(name)
        regs = gb.register_file
        if wram_bank is not None:
            gb.memory[0xFF70] = wram_bank  # rSVBK
        if address >= 0x4000:
            gb.memory[0x2000] = bank
            self.game.write("hROMBank", bytes([bank]))
        sp = regs.SP - 2
        gb.memory[sp] = self.spin & 0xFF
        gb.memory[sp + 1] = self.spin >> 8
        regs.SP = sp
        regs.A, regs.B, regs.C = a, bc >> 8, bc & 0xFF
        regs.D, regs.E, regs.HL = de >> 8, de & 0xFF, hl
        regs.PC = address
        for _ in range(frames):
            self.game.tick(1)
            if regs.PC in (self.spin, self.spin + 1):
                return regs
        self.fail(f"{name} did not return")

    def species_id(self, index):
        return self.call("GetPokemonIDFromIndex", hl=index).A

    def test_constants(self):
        self.assertLess(MONS["TAUROS_P"], 0x100)  # ApplyMonForm's compare needs this
        self.assertEqual(MONS["TAUROS_P_WATER"], MONS["TAUROS_P_FIRE"] + 1)

    def test_apply_mon_form(self):
        for form, (index, _) in FORMS.items():
            for noise in (0, NOISE):
                with self.subTest(form=form, noise=noise):
                    self.setUp()
                    regs = self.call("ApplyMonForm", a=form | noise,
                                     bc=0x1234, de=0x5678, hl=MONS["TAUROS_P"])
                    self.assertEqual(regs.HL, MONS[index])
                    self.assertEqual((regs.B, regs.C, regs.D, regs.E), (0x12, 0x34, 0x56, 0x78))

    def test_other_species_unchanged(self):
        for index in (MONS["TAUROS"], MONS["UNOWN"], MONS["TAUROS_P_FIRE"],
                      MONS["TAUROS_P_WATER"], 0x100 | MONS["TAUROS_P"], 0):
            with self.subTest(index=hex(index)):
                self.setUp()
                regs = self.call("ApplyMonForm", a=FORM_1 | FORM_2 | NOISE,
                                 bc=0x1234, de=0x5678, hl=index)
                self.assertEqual(regs.HL, index)
                self.assertEqual((regs.B, regs.C, regs.D, regs.E), (0x12, 0x34, 0x56, 0x78))

    def test_base_data_uses_form(self):
        for form, (_, types) in FORMS.items():
            with self.subTest(form=form):
                self.setUp()
                self.game.write("wCurSpecies", bytes([self.species_id(MONS["TAUROS_P"])]))
                self.game.write("wBufferMonForm", bytes([form | NOISE]))
                self.call("GetBaseData")
                got = self.game.read("wBaseType1", 2)
                self.assertEqual(tuple(got), tuple(TYPES[t] for t in types))

    def test_form_letter_round_trip(self):
        """GetTaurosForm2 stores the form in wUnownLetter; the pic loader reads it."""
        _, scratch = self.game.symbol("wBufferMonForm")
        for form, (index, _) in FORMS.items():
            with self.subTest(form=form):
                self.setUp()
                self.game.write("wBufferMonForm", bytes([form | NOISE]))
                self.call("GetTaurosForm2", bc=scratch)
                self.assertEqual(self.game.read("wUnownLetter")[0], form)
                self.game.write("wCurPartySpecies", bytes([self.species_id(MONS["TAUROS_P"])]))
                regs = self.call("GetPicIndirectPointer")
                self.assertEqual(regs.B << 8 | regs.C, MONS[index])  # pic pointer index

    def test_party_icon_uses_form(self):
        for form, (index, _) in FORMS.items():
            with self.subTest(form=form):
                self.setUp()
                self.game.write("wCurPartyMon", bytes([1]))
                self.game.write("wPartyMon1CaughtTime", bytes([form | NOISE]),
                                offset=self.party_struct_length())
                regs = self.call("CheckTaurosIcon", hl=MONS["TAUROS_P"])
                self.assertEqual(regs.HL, MONS[index])
        self.setUp()
        regs = self.call("CheckTaurosIcon", hl=MONS["TAUROS"])
        self.assertEqual(regs.HL, MONS["TAUROS"])

    def tauros_id(self):
        return self.species_id(MONS["TAUROS_P"])

    def test_palette_uses_form(self):
        _, palettes = self.game.symbol("PokemonPalettes")
        _, scratch = self.game.symbol("wBufferMonForm")
        for form, (index, _) in FORMS.items():
            with self.subTest(form=form):
                self.setUp()
                tauros = self.tauros_id()
                self.game.write("wBufferMonForm", bytes([form | NOISE]))
                regs = self.call("_GetMonPalettePointer", a=tauros, bc=scratch)
                self.assertEqual(regs.HL, palettes + MONS[index] * 8)
                self.assertEqual(regs.A, tauros)  # still preserved for callers

    def test_pc_icon_uses_form(self):
        for form, (index, _) in FORMS.items():
            with self.subTest(form=form):
                self.setUp()
                self.game.write("wBufferMonSpecies", bytes([self.tauros_id()]))
                self.game.write("wBufferMonCaughtTime", bytes([form | NOISE]))
                regs = self.call("BillsPC_GetBufferMonIndex")
                self.assertEqual(regs.HL, MONS[index])

    def test_pic_animation_uses_form(self):
        for form, (index, _) in FORMS.items():
            with self.subTest(form=form):
                self.setUp()
                tauros = self.tauros_id()
                self.game.write("wPokeAnimUnownLetter", bytes([form]))
                regs = self.call("AnimTaurosCheck", a=tauros, bc=0x1234, de=0x5678,
                                 wram_bank=2)
                self.assertEqual(regs.HL, MONS[index])
                self.assertEqual((regs.B, regs.C, regs.D, regs.E), (0x12, 0x34, 0x56, 0x78))

    def test_set_pokemon_form_copies_form_bits(self):
        for form in FORMS:
            with self.subTest(form=form):
                self.setUp()
                self.game.write("wTempEnemyMonSpecies", bytes([self.tauros_id()]))
                self.game.write("wBufferMonForm", bytes([form | NOISE]))
                self.game.write("wEnemyMonForm", bytes([0b00100001]))
                self.call("SetPokemonForm")
                self.assertEqual(self.game.read("wEnemyMonForm")[0], 0b00100001 | form)
        self.setUp()  # other species keep their form byte
        self.game.write("wTempEnemyMonSpecies", bytes([self.species_id(MONS["TAUROS"])]))
        self.game.write("wBufferMonForm", bytes([FORM_1]))
        self.game.write("wEnemyMonForm", bytes([0]))
        self.call("SetPokemonForm")
        self.assertEqual(self.game.read("wEnemyMonForm")[0], 0)

    def test_caught_mon_copies_battle_gender_shiny_form(self):
        _, target = self.game.symbol("wBufferMonForm")
        for source in (0, 0xFF, 0b00101000, 0b00010100, 0b11000011):
            with self.subTest(source=bin(source)):
                self.setUp()
                self.game.write("wBattleMode", bytes([1]))
                self.game.write("wEnemyForm", bytes([source]))
                self.game.write("wBufferMonForm", bytes([0b11000000]))
                self.call("SetGenderShininess", hl=target)
                self.assertEqual(self.game.read("wBufferMonForm")[0],
                                 0b11000000 | (source & 0b00111100))

    def test_roll_tauros_form(self):
        _, target = self.game.symbol("wBufferMonForm")
        seen = set()
        for frame in range(60):
            self.setUp()
            self.game.tick(frame)  # vary the RNG
            self.game.write("wBufferMonForm", bytes([0b11110000]))
            self.call("RollTaurosForm", hl=target)
            got = self.game.read("wBufferMonForm")[0]
            self.assertEqual(got & 0b11110011, 0b11110000)
            seen.add(got & (FORM_1 | FORM_2))
        self.assertEqual(seen, {0, FORM_1, FORM_2})

    def assert_trade_pic_form(self, form, types):
        self.assertEqual(self.game.read("wUnownLetter")[0], form)  # pic and animation
        self.assertEqual(self.game.read("wBufferMonForm")[0], form | NOISE)  # base data
        got = self.game.read("wBaseType1", 2)
        self.assertEqual(tuple(got), tuple(TYPES[t] for t in types))

    def test_received_trademon_pic_uses_form(self):
        """GetTrademonFrontpic used to give GetUnownLetter no form pointer."""
        for form, (_, types) in FORMS.items():
            with self.subTest(form=form):
                self.setUp()
                self.game.write("wOTTrademonSpecies", bytes([self.tauros_id()]))
                self.game.write("wOTTrademonCaughtTime", bytes([form | NOISE]))
                self.game.write("wBufferMonForm", bytes([0xFF ^ form]))  # stale form
                self.game.write("wUnownLetter", bytes([0xFF]))
                self.call("GetTrademonFrontpic", frames=120)
                self.assert_trade_pic_form(form, types)

    def test_trade_animation_pics_use_form(self):
        for side in ("wPlayerTrademonCaughtTime", "wOTTrademonCaughtTime"):
            _, pointer = self.game.symbol(side)
            _, dvs = self.game.symbol("wOTTrademonDVs")
            tiles = 0x8000  # vTiles0
            for form, (_, types) in FORMS.items():
                with self.subTest(side=side, form=form):
                    self.setUp()
                    self.game.write(side, bytes([form | NOISE]))
                    self.game.write("wBufferMonForm", bytes([0xFF ^ form]))
                    self.call("TradeAnim_GetFrontpic", a=self.tauros_id(), bc=pointer,
                              de=tiles, hl=dvs, frames=120)
                    self.assert_trade_pic_form(form, types)

    def party_struct_length(self):
        _, first = self.game.symbol("wPartyMon1")
        _, second = self.game.symbol("wPartyMon2")
        return second - first


if __name__ == "__main__":
    unittest.main()
