#!/usr/bin/env python3
"""Huffman compression for dialogue text (decoder: engine/text/huffman.asm).

Usage (from the repository root):
  python3 tools/huffman.py gen [--raw]  write build/huffman/ (the Makefile runs this)
  python3 tools/huffman.py train        retrain data/text/huffman_tables.asm
  python3 tools/huffman.py stats        print what gen would compress
  python3 tools/huffman.py verify       decode every compressed segment again

RGBDS 0.4.1 can't encode text in macros, so this runs before rgbasm. `gen` reads
every source file the English builds include and finds the dialogue segments: a
`text` line and the line/para/cont/next/next1/done/prompt lines after it, up to
the first "@", "<DONE>" or "<PROMPT>". Each segment that comes out smaller is
written as TX_START, "<CTXT>" and code bits, spread over the segment's own lines
so line numbers stay the same. The copies go in build/huffman/ with their
INCLUDEs pointed at each other; files with nothing to compress are used as they
are. Anything unusual (a label, command, conditional or macro argument inside a
segment, a character with no charmap entry, "<CR>") stays uncompressed.
--raw writes every segment it finds uncompressed, as db bytes: the ROM must then
be identical to a build from the original sources (a check of this tool).

The model comes from data/text/huffman_tables.asm, which is the decoder's own
data. New or edited text needs no retraining (any byte can be encoded); retrain
after large text changes to keep the model tuned.

Model and trainer from Johto Frontier's tools/huffman.py, based on Polished
Crystal's utils/huffman.py (Rangi42/polishedcrystal, PR #1697 by vulcandth): a
paired Huffman model with one code tree per previous character, plus
multi-letter word tokens and a frequency-ordered literal table.

Tokens (8-bit): 0..126 multi-letter tokens (letter pairs and words), 127..254
literals (LITERALS[token - 127]), 255 = escape + 8 bits of a raw character.
"""
import hashlib
import heapq
import json
import os
import re
import sys
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLES_ASM = os.path.join(ROOT, 'data/text/huffman_tables.asm')
CHARMAP = os.path.join(ROOT, 'charmap.asm')
OUT_DIR = 'build/huffman'
SEGMENT_LOG = os.path.join(ROOT, OUT_DIR, 'segments.txt')
CACHE = os.path.join(ROOT, OUT_DIR, 'cache.json')

SPACE = 0x7f
ESCAPE = 0xff
FIRST_LITERAL = 0x7f
INF = 1 << 20
MARKER = 0x01  # "<CTXT>"
CR = 0x16  # "<CR>" reads the byte after it: not supported in compressed text
TERMINATORS = {0x50, 0x57, 0x58}  # "@", "<DONE>", "<PROMPT>"
VOWELS = {0x80, 0x84, 0x88, 0x8e, 0x94, 0xa0, 0xa4, 0xa8, 0xae, 0xb4}
# space and the line controls/terminators share one context
BOUNDARIES = {SPACE, 0x4e, 0x4f, 0x50, 0x51, 0x55, 0x57, 0x58}
N_FREQUENT = 60  # previous characters with a tree of their own (+3 shared trees)
# word tokens (charmap bytes, all >= $7f so the decoder can print them directly)
WORDS = [
    "a7a47f", "aeb47f", "7fb3a7", "a7a0b3", "a8b3a7", "b8aeb4", "aead7f", "aeb5a4",
    "b3ae7f", "b3d47f", "a7a4b1a4", "7fb3ae", "a7a8b2", "ada67f", "7faea5", "b3a7a4",
    "a0b5a4", "7fa7a0", "a4b27f", "a4b17f", "7fa8b3", "7fa1a4", "b3a77f", "7fabae",
    "a8b27f", "a47fa0", "a4a4af", "7fa8b2", "b1a0a8ada4b1", "a0aaa4", "a4a37f", "7fa8ad",
    "b3b3aba4", "a8a6a7b3", "7fadae", "7fb4af", "a0abab", "aeaeaa", "a0a2aa", "7fa07f",
    "a4ad7f", "aeada4", "7fb1a4", "b3b27f", "a0b27f", "7fb6a0", "aeb4a6a7", "aea57f",
    "7fa3ae", "aeade8", "a4a2b3", "a0b37f", "a7a8ad", "7fa5aeb1", "b4b17f", "a0adb3",
    "ada37f", "a8ad7f", "b4aba3", "aeac7f", "b3a4b1", "a4b5a4", "ae7fb3",
]


def ranked(counts):
    return sorted(counts, key=lambda token: (-counts[token], token))


def pairable(byte):
    return byte == SPACE or 0x80 <= byte <= 0x99 or 0xa0 <= byte <= 0xb9


def canonical_groups(frequencies):
    selected = [t for t in ranked(frequencies) if frequencies[t] >= 8][:160]
    weights = {token: frequencies[token] for token in selected}
    weights[ESCAPE] = 1 + sum(frequencies.values()) - sum(weights.values())
    if len(weights) == 1:
        weights[SPACE] = 1
    heap = [(weight, token, [token]) for token, weight in weights.items()]
    heapq.heapify(heap)
    lengths = Counter()
    serial = 256
    while len(heap) > 1:
        a, _, left = heapq.heappop(heap)
        b, _, right = heapq.heappop(heap)
        leaves = left + right
        lengths.update(leaves)
        heapq.heappush(heap, (a + b, serial, leaves))
        serial += 1
    if max(lengths.values()) > 17:
        raise ValueError('a Huffman code is longer than 17 bits')
    return [sorted(t for t in lengths if lengths[t] == n) for n in range(1, max(lengths.values()) + 1)]


def tree_lengths(trees):
    """Bits per token in each tree; a literal missing from a tree is escaped, a
    multi-letter token missing from it can't be used."""
    out = []
    for groups in trees:
        direct = {t: n for n, g in enumerate(groups, 1) for t in g}
        esc = direct[ESCAPE] + 8
        out.append([min(direct[t], esc) if t in direct else (esc if t >= FIRST_LITERAL else INF)
                    for t in range(256)])
    return out


def tree_codes(groups):
    code, table = 0, {}
    for n, g in enumerate(groups, 1):
        code <<= 1
        for t in g:
            table[t] = (n, code)
            code += 1
    return table


class Model:
    def __init__(self, segs, words=WORDS, n_frequent=N_FREQUENT):
        freq = Counter(b for s in segs for b in s)
        self.lit = {b: FIRST_LITERAL + i for i, b in enumerate(ranked(freq)[:ESCAPE - FIRST_LITERAL])}
        previous, adjacent = Counter(), Counter()
        for data in segs:
            previous.update(b for b in data[:-1] if b not in BOUNDARIES)
            adjacent.update((a, b) for a, b in zip(data, data[1:]) if pairable(a) and pairable(b))
        words = [bytes.fromhex(w) for w in words]
        assert all(min(w) >= SPACE for w in words)
        self.multi = {}
        for i, (a, b) in enumerate(ranked(adjacent)[:FIRST_LITERAL - len(words)]):
            self.multi[bytes((a, b))] = i
        for i, w in enumerate(words, len(self.multi)):
            self.multi[w] = i
        self.contexts = [0 if b in BOUNDARIES else 1 if b in VOWELS else 2 for b in range(256)]
        for i, b in enumerate(ranked(previous)[:n_frequent], 3):
            self.contexts[b] = i
        self.n_trees = 3 + min(n_frequent, len(previous))
        self.setup()

    def setup(self):
        self.tok_len = {t: len(w) for w, t in self.multi.items()}
        self.lengths_set = sorted({len(w) for w in self.multi}, reverse=True)

    def parse(self, data, lengths):
        """Fewest bits for data, and the token chosen at each position (working
        backwards; a multi-letter token wins ties, the shorter of two wins)."""
        n = len(data)
        cost = [0] * (n + 1)
        choice = [0] * n
        for i in range(n - 1, -1, -1):
            bits = lengths[self.contexts[data[i - 1] if i else SPACE]]
            t = self.lit.get(data[i])
            if t is None or bits[t] >= bits[ESCAPE] + 8:
                tok, best = -1, bits[ESCAPE] + 8 + cost[i + 1]
            else:
                tok, best = t, bits[t] + cost[i + 1]
            for L in self.lengths_set:
                if i + L <= n:
                    m = self.multi.get(data[i:i + L])
                    if m is not None and bits[m] < INF and bits[m] + cost[i + L] <= best:
                        tok, best = m, bits[m] + cost[i + L]
            cost[i] = best
            choice[i] = tok
        return cost, choice

    def count(self, segs, lengths):
        counts = [Counter() for _ in range(self.n_trees)]
        total = []
        for data in segs:
            cost, choice = self.parse(data, lengths)
            total.append(cost[0])
            i = 0
            while i < len(data):
                tok = choice[i]
                c = counts[self.contexts[data[i - 1] if i else SPACE]]
                if tok < 0:
                    c[ESCAPE] += 1
                    i += 1
                else:
                    c[tok] += 1
                    i += self.tok_len[tok] if tok < FIRST_LITERAL else 1
        return counts, total

    def train(self, segs, rounds=10):
        counts, _ = self.count(segs, [[1] * 256] * self.n_trees)
        best = None
        for _ in range(rounds):
            trees = [canonical_groups(c) for c in counts]
            lengths = tree_lengths(trees)
            new_counts, bits = self.count(segs, lengths)
            size = sum(min(len(s), 1 + (b + 7) // 8) for s, b in zip(segs, bits))
            size += sum(2 + len(g) for t in trees for g in t)
            if best is None or size < best[0]:
                best = (size, trees, lengths)
            if new_counts == counts:
                break
            counts = new_counts
        self.trees, self.lengths = best[1], best[2]
        self.codes = [tree_codes(g) for g in self.trees]
        return self

    def encode(self, data):
        """"<CTXT>" and the code bits for one segment, or None if that isn't
        smaller than the segment itself."""
        cost, choice = self.parse(data, self.lengths)
        if not 1 + (cost[0] + 7) // 8 < len(data):
            return None
        acc, nbits, out, i = 0, 0, bytearray([MARKER]), 0
        while i < len(data):
            tab = self.codes[self.contexts[data[i - 1] if i else SPACE]]
            tok = choice[i]
            if tok < 0:
                n, c = tab[ESCAPE][0] + 8, tab[ESCAPE][1] << 8 | data[i]
                i += 1
            else:
                n, c = tab[tok]
                i += self.tok_len[tok] if tok < FIRST_LITERAL else 1
            acc, nbits = acc << n | c, nbits + n
            while nbits >= 8:
                nbits -= 8
                out.append(acc >> nbits & 0xff)
            acc &= (1 << nbits) - 1
        if nbits:
            out.append(acc << (8 - nbits) & 0xff)
        return bytes(out)

    def decode(self, rom, pos):
        """Decode the "<CTXT>" segment at rom[pos] as the game does; returns
        (bytes, end)."""
        assert rom[pos] == MARKER
        rev = [{v: t for t, v in c.items()} for c in self.codes]
        inv_lit = {t: b for b, t in self.lit.items()}
        inv_multi = {t: w for w, t in self.multi.items()}
        p, bit = pos + 1, 0
        out = bytearray()

        def getbit():
            nonlocal p, bit
            v = rom[p] >> (7 - bit) & 1
            bit += 1
            if bit == 8:
                p, bit = p + 1, 0
            return v
        while True:
            table = rev[self.contexts[out[-1] if out else SPACE]]
            n = c = 0
            while (n, c) not in table:
                c, n = c << 1 | getbit(), n + 1
                if n > 24:
                    raise ValueError(f'bad code at {pos:#x}')
            tok = table[(n, c)]
            if tok == ESCAPE:
                v = 0
                for _ in range(8):
                    v = v << 1 | getbit()
                out.append(v)
            elif tok < FIRST_LITERAL:
                out += inv_multi[tok]
            else:
                out.append(inv_lit[tok])
            if out[-1] in TERMINATORS:
                return bytes(out), p + (1 if bit else 0)

    def write_tables(self, path):
        L = ['; Generated by tools/huffman.py train; do not edit by hand.',
             '; Huffman text decoder tables (engine/text/huffman.asm).', '',
             'HfContexts:', '; previous character -> 2 * tree']
        for i in range(0, 256, 16):
            L.append('\tdb ' + ', '.join(str(2 * c) for c in self.contexts[i:i + 16]))
        inv_lit = {t: b for b, t in self.lit.items()}
        L += ['', 'HfLiterals:', '; token - $7f -> character']
        lits = [inv_lit.get(t, 0) for t in range(FIRST_LITERAL, ESCAPE)]
        for i in range(0, len(lits), 16):
            L.append('\tdb ' + ', '.join(f'${b:02x}' for b in lits[i:i + 16]))
        L += ['', 'HfStrings:', '; token -> its characters (0-terminated)']
        inv_multi = {t: w for w, t in self.multi.items()}
        for t in range(len(inv_multi)):
            L.append(f'\tdw HfString{t}')
        for t in range(len(inv_multi)):
            L.append(f'HfString{t}: db ' + ', '.join(f'${b:02x}' for b in inv_multi[t]) + ', 0')
        L += ['', 'HfTrees:']
        for t in range(self.n_trees):
            L.append(f'\tdw HfTree{t}')
        for t, groups in enumerate(self.trees):
            L.append(f'HfTree{t}:')
            L.append('; per code length: number of codes, distance to the end of their symbols')
            rank = 0
            for g in groups:
                rank += len(g)
                L.append(f'\tdb {len(g)}')
                L.append(f'\tdb HfSymbols{t} + {rank} - @')
            L.append(f'HfSymbols{t}:')
            syms = [s for g in groups for s in g]
            for i in range(0, len(syms), 16):
                L.append('\tdb ' + ', '.join(f'${s:02x}' for s in syms[i:i + 16]))
            L.append(f'\tassert @ - HfTree{t} < 256')
        write_file(path, '\n'.join(L) + '\n', newline='\n')


def read_file(path, mode='r', **kw):
    with open(path, mode, **kw) as f:
        return f.read()


def write_file(path, text, **kw):
    with open(path, 'w', **kw) as f:
        f.write(text)


def load_tables():
    """A model built from huffman_tables.asm (the game's own data)."""
    text = read_file(TABLES_ASM)

    def block(label):
        body = text.split(label + ':\n', 1)[1]
        vals = []
        for line in body.splitlines():
            if not line.startswith(('\tdb', ';')):
                break
            if line.startswith('\tdb'):
                vals += [int(x.strip().lstrip('$'), 16 if '$' in x else 10) for x in line[4:].split(',')]
        return vals
    m = Model.__new__(Model)
    m.contexts = [c // 2 for c in block('HfContexts')]
    m.lit = {b: FIRST_LITERAL + i for i, b in enumerate(block('HfLiterals')) if b}  # 0 = an unused slot
    m.multi = {}
    for t, body in re.findall(r'HfString(\d+): db (.*)', text):
        m.multi[bytes(int(x.strip()[1:], 16) for x in body.split(',')[:-1])] = int(t)
    trees = []
    for t, counts, syms in re.findall(r'HfTree(\d+):\n;[^\n]*\n((?:\tdb \d+\n\tdb HfSymbols[^\n]*\n)*)HfSymbols\d+:\n((?:\tdb \$[^\n]*\n)*)', text):
        n = [int(x) for x in re.findall(r'\tdb (\d+)\n', counts)]
        sy = [int(x, 16) for x in re.findall(r'\$([0-9a-f]{2})', syms)]
        groups, i = [], 0
        for c in n:
            groups.append(sy[i:i + c])
            i += c
        trees.append(groups)
    m.trees = trees
    m.n_trees = len(trees)
    m.codes = [tree_codes(g) for g in trees]
    m.lengths = tree_lengths(trees)
    m.setup()
    return m


# --- reading the sources ---------------------------------------------------------
def load_charmap():
    cmap = {}
    for m in re.finditer(r'^\s*charmap\s+"((?:[^"\\]|\\.)*)"\s*,\s*\$([0-9a-fA-F]+)',
                         read_file(CHARMAP, encoding='utf-8'), re.M):
        cmap[m.group(1).replace('\\"', '"')] = int(m.group(2), 16)
    return cmap


class Charmap:
    def __init__(self):
        self.map = load_charmap()
        self.longest = max(len(k) for k in self.map)

    def convert(self, s):
        """The bytes rgbasm writes for s (longest match first), or None if a
        character has no entry."""
        out, i = [], 0
        while i < len(s):
            for n in range(min(self.longest, len(s) - i), 0, -1):
                b = self.map.get(s[i:i + n])
                if b is not None:
                    out.append(b)
                    i += n
                    break
            else:
                return None
        return out


CONTINUE = {'line': 0x4f, 'para': 0x51, 'cont': 0x55, 'next': 0x4e, 'next1': 0x4d,
            'done': 0x57, 'prompt': 0x58}
RE_MACRO = re.compile(r'^\s*(?:\w+:\s*MACRO\b|MACRO\b)', re.I)
RE_ENDM = re.compile(r'^\s*ENDM\b', re.I)
RE_COND = re.compile(r'^\s*(if|ifdef|ifndef|elif|else|endc)\b', re.I)
RE_INCLUDE = re.compile(r'^(\s*INCLUDE\s+")([^"]+)(".*)$', re.I | re.S)
RE_TEXT = re.compile(r'^(\s*)((?:[A-Za-z_][\w.]*:{1,2}\s*)?)text\b(.*)$', re.S)
RE_CONT = re.compile(r'^\s*(line|para|cont|next1|next|done|prompt)\b(.*)$', re.S)
RE_NUM = re.compile(r'^(?:\$[0-9a-fA-F]+|%[01]+|&[0-7]+|\d+)$')
RE_LABEL = re.compile(r'^([A-Za-z_]\w*):')
RE_TEXT_FAR = re.compile(r'^\s*text_far\s+(\w+)')
# The radio copies its lines into wRadioText (CopyRadioTextToRAM) and prints them
# from RAM, where "<CTXT>" is a plain tile: text in these files, and the text
# they point to with text_far, stays uncompressed.
RAW_TEXT_FILES = ('engine/pokegear/radio.asm', 'data/radio/')


def split_comment(line):
    """(code, comment) with the comment starting at a ";" outside a string."""
    q = False
    for i, ch in enumerate(line):
        if ch == '"':
            q = not q
        elif ch == ';' and not q:
            return line[:i], line[i:]
    return line, ''


def parse_args(args, cmap):
    """The bytes of a text macro's arguments, or None if they aren't plain
    strings and numbers."""
    args = args.strip()
    if not args:
        return []
    if not args.startswith(','):
        return None
    out = []
    for m in re.finditer(r'\s*,\s*("(?:[^"\\]|\\.)*"|[^,"]+)', args):
        a = m.group(1).strip()
        if a.startswith('"'):
            body = a[1:-1]
            if '\\' in body or '{' in body:
                return None
            b = cmap.convert(body)
            if b is None:
                return None
            out += b
        elif RE_NUM.match(a):
            v = int(a[1:], {'$': 16, '%': 2, '&': 8}[a[0]]) if a[0] in '$%&' else int(a)
            if not 0 <= v <= 255:
                return None
            out.append(v)
        else:
            return None
    # the pieces must cover the arguments exactly
    if re.sub(r'\s*,\s*("(?:[^"\\]|\\.)*"|[^,"]+)', '', args).strip():
        return None
    return out


class Segment:
    def __init__(self, path, first, owner):
        self.path, self.first, self.owner = path, first, owner  # owner: label above it
        self.lines = []   # (line index, is content)
        self.data = []
        self.indent = self.label = ''
        self.keep_raw = path.startswith(RAW_TEXT_FILES)


def scan_file(path, cmap):
    """(lines, complete dialogue segments, INCLUDE targets, text_far targets) of
    one source file. The first argument of a `text` line is preceded by a comma
    in the macro, so `text "..."` becomes the arguments ', "..."'."""
    with open(os.path.join(ROOT, path), encoding='utf-8', errors='surrogateescape',
              newline='') as f:
        lines = f.read().splitlines(True)
    segments, includes, far = [], [], []
    seg = None
    in_macro = False
    owner = None
    for i, line in enumerate(lines):
        code, _ = split_comment(line.rstrip('\r\n'))
        if in_macro:
            if RE_ENDM.match(code):
                in_macro = False
            continue
        if RE_MACRO.match(code):
            seg = None
            in_macro = True
            continue
        m = RE_LABEL.match(code)
        if m:
            owner = m.group(1)
        m = RE_TEXT_FAR.match(code)
        if m:
            far.append(m.group(1))
        m = RE_INCLUDE.match(code)
        if m:
            includes.append(m.group(2))
        if seg is not None:
            if not code.strip():
                seg.lines.append((i, False))
                continue
            m = RE_CONT.match(code)
            data = parse_args(',' + m.group(2) if m and m.group(2).strip() else '', cmap) if m else None
            if m and data is not None:
                seg.lines.append((i, True))
                if add_bytes(seg, [CONTINUE[m.group(1)]] + data):
                    segments.append(seg)
                    seg = None
                elif seg.data is None:
                    seg = None
                continue
            seg = None  # anything else: the segment stays as written
        m = RE_TEXT.match(code)
        if m and not RE_COND.match(code):
            rest = m.group(3)
            data = parse_args(',' + rest if rest.strip() else '', cmap)
            if data is None or not data:
                continue
            seg = Segment(path, i, owner)
            seg.indent, seg.label = m.group(1), m.group(2)
            seg.lines.append((i, True))
            if add_bytes(seg, data):
                segments.append(seg)
                seg = None
            elif seg.data is None:
                seg = None
    return lines, segments, includes, far


def add_bytes(seg, data):
    """Add a line's bytes; True when the segment is complete. A terminator that
    isn't the line's last byte spoils the segment (seg.data = None)."""
    for k, b in enumerate(data):
        seg.data.append(b)
        if b in TERMINATORS:
            if k != len(data) - 1:
                seg.data = None
                return False
            return True
    return False


def root_objects():
    text = read_file(os.path.join(ROOT, 'Makefile'))
    block = re.search(r'^crystal_obj := \\\n((?:.*\\\n)*.*\n)', text, re.M).group(1)
    return [o + '.asm' for o in re.findall(r'([\w/]+)\.o', block)]


def scan_sources():
    """{path: (lines, segments, includes)} for every source file the English
    builds can include (all conditional branches), and the root files."""
    cmap = Charmap()
    roots = root_objects()
    files, todo = {}, list(roots)
    while todo:
        path = todo.pop()
        if path in files or not os.path.isfile(os.path.join(ROOT, path)):
            continue
        files[path] = scan_file(path, cmap)
        todo += files[path][2]
    raw_labels = {label for path, f in files.items() if path.startswith(RAW_TEXT_FILES)
                  for label in f[3]}
    for f in files.values():
        for seg in f[1]:
            seg.keep_raw |= seg.owner in raw_labels
    return roots, files


def usable(seg):
    return CR not in seg.data and not seg.keep_raw


# --- gen --------------------------------------------------------------------------
def gen(raw=False):
    roots, files = scan_sources()
    model = None if raw else load_tables()
    digest = hashlib.sha1(read_file(TABLES_ASM, 'rb')).hexdigest() if not raw else 'raw'
    cache = {}
    if os.path.exists(CACHE):
        try:
            c = json.loads(read_file(CACHE))
            if c.get('model') == digest:
                cache = c['segments']
        except (ValueError, KeyError):
            pass
    new_cache = {}
    log = []
    changed = {}  # path -> new lines
    for path, (lines, segments, _, _) in files.items():
        out = None
        for seg in segments:
            if not usable(seg):
                continue
            key = bytes(seg.data).hex()
            if raw:
                stored = bytes(seg.data)
            else:
                if key in cache:
                    stored = bytes.fromhex(cache[key]) if cache[key] else None
                else:
                    stored = model.encode(bytes(seg.data))
                new_cache[key] = stored.hex() if stored else ''
                if stored is None:
                    log.append(f'{path}:{seg.first + 1} {key} -')
                    continue
            log.append(f'{path}:{seg.first + 1} {key} {stored.hex()}')
            if out is None:
                out = list(lines)
            rewrite(out, seg, stored)
        if out is not None:
            changed[path] = out
    # mirror every file that changed or includes a mirrored file
    mirrored = set(changed) | set(roots)
    grew = True
    while grew:
        grew = False
        for path, (_, _, includes, _) in files.items():
            if path not in mirrored and any(inc in mirrored for inc in includes):
                mirrored.add(path)
                grew = True
    written = 0
    for path in sorted(mirrored):
        if path not in files:
            sys.exit(f'huffman.py: {path} not found')
        lines = changed.get(path, files[path][0])
        text = ''.join(redirect(line, mirrored) for line in lines)
        written += write_if_changed(os.path.join(ROOT, OUT_DIR, path), text)
    os.makedirs(os.path.dirname(CACHE), exist_ok=True)
    if not raw:
        write_file(CACHE, json.dumps({'model': digest, 'segments': new_cache}))
    write_if_changed(SEGMENT_LOG, '\n'.join(log) + '\n')
    return written, log


def rewrite(out, seg, stored):
    """Write the stored bytes over the segment's content lines (TX_START first)."""
    content = [i for i, c in seg.lines if c]
    per = -(-len(stored) // len(content))
    for k, i in enumerate(content):
        chunk = stored[k * per:(k + 1) * per]
        eol = '\r\n' if out[i].endswith('\r\n') else '\n'
        if k == 0:
            body = ', '.join(['TX_START'] + [f'${b:02x}' for b in chunk])
            out[i] = f'{seg.indent}{seg.label}db {body}{eol}'
        elif chunk:
            out[i] = '\tdb ' + ', '.join(f'${b:02x}' for b in chunk) + eol
        else:
            out[i] = eol


def redirect(line, mirrored):
    m = RE_INCLUDE.match(line)
    if m and m.group(2) in mirrored:
        return f'{m.group(1)}{OUT_DIR}/{m.group(2)}{m.group(3)}'
    return line


def write_if_changed(path, text):
    enc = {'encoding': 'utf-8', 'errors': 'surrogateescape', 'newline': ''}
    if os.path.exists(path) and read_file(path, **enc) == text:
        return 0
    os.makedirs(os.path.dirname(path), exist_ok=True)
    write_file(path, text, **enc)
    return 1


# --- train, stats, verify ---------------------------------------------------------
def corpus():
    """The segments to train on (French builds keep raw text: not their files)."""
    _, files = scan_sources()
    return [bytes(s.data) for path, (_, segs, _, _) in files.items() if 'french' not in path
            for s in segs if usable(s)]


def table_size(m):
    return 256 + (ESCAPE - FIRST_LITERAL) + 2 * len(m.multi) + sum(len(w) + 1 for w in m.multi) \
        + 2 * m.n_trees + sum(2 + len(g) for t in m.trees for g in t)


def train():
    segs = corpus()
    m = Model(segs).train(segs)
    for s in segs:
        e = m.encode(s)
        if e is not None:
            assert m.decode(e + b'\0' * 4, 0)[0] == s
    m.write_tables(TABLES_ASM)
    print('wrote', os.path.relpath(TABLES_ASM, ROOT))
    stats(m, segs)


def stats(m=None, segs=None):
    m = m or load_tables()
    segs = segs if segs is not None else corpus()
    enc = [m.encode(s) for s in segs]
    raw = sum(map(len, segs))
    stored = sum(len(e) if e else len(s) for s, e in zip(segs, enc))
    print(f'{len(segs)} segments ({sum(e is not None for e in enc)} compressed), '
          f'{raw:,} -> {stored:,} bytes (+{table_size(m):,} of tables): saves {raw - stored - table_size(m):,}; '
          f'{m.n_trees} trees, {len(m.multi)} multi-letter tokens')


def verify():
    """Decode every segment gen compressed (with the decoder's own tables)."""
    m = load_tables()
    bad = n = 0
    for line in read_file(SEGMENT_LOG).splitlines():
        where, raw, stored = line.split()
        if stored == '-':
            continue
        n += 1
        raw, stored = bytes.fromhex(raw), bytes.fromhex(stored)
        d, end = m.decode(stored + b'\0' * 4, 0)
        if d != raw or end != len(stored):
            bad += 1
            if bad <= 5:
                print('mismatch:', where)
    print(f'{n} compressed segments: {bad} mismatches')
    return bad == 0


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ''
    if cmd == 'gen':
        written, log = gen(raw='--raw' in sys.argv)
        if '-v' in sys.argv:
            print(f'huffman.py: {len(log)} segments, {written} files written', file=sys.stderr)
    elif cmd == 'train':
        train()
    elif cmd == 'stats':
        stats()
    elif cmd == 'verify':
        sys.exit(0 if verify() else 1)
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main()
