; Huffman text decoder. tools/huffman.py compresses the dialogue at build time
; and writes the model in data/text/huffman_tables.asm. Ported from Johto
; Frontier, based on Polished Crystal's paired Huffman text (vulcandth, Rangi42).
;
; A compressed segment is "<CTXT>" and a bit stream. Each token is read with the
; code tree of the previous character: a literal (one character), an escape and
; 8 bits (one raw character), or a token of several characters. The segment ends
; with the token that ends in "@", "<DONE>" or "<PROMPT>".
;
; Reader state (HRAM): hHfSrcLo/Hi = next source byte, hHfBits = bits left in
; the current byte (shifted out from the top, above a 1 that marks the end),
; hHfBank = the source's bank. HfRefill (home/text.asm) reads the source.

HF_FIRST_LITERAL EQU $7f
HF_ESCAPE        EQU $ff

HfReadToken::
; Read one token, with the tree for the previous character a.
; Returns carry clear and the character in a, or carry set, the token's
; characters (0-terminated, in this bank) at hl and its last character in a.
	ld e, a
	ld d, 0
	ld hl, HfContexts
	add hl, de
	ld e, [hl]
	ld hl, HfTrees
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ldh a, [hHfSrcLo]
	ld e, a
	ldh a, [hHfSrcHi]
	ld d, a
	ldh a, [hHfBits]
	ld c, a
; Each code length has a count and the distance to the end of its symbols.
; a = the code read so far, less all the shorter codes.
	xor a
.read_bit
	sla c
	call z, HfRefill
	rla
	sub [hl]
	inc hl
	jr c, .found
	inc hl
	jr .read_bit

.found
	add [hl]
	add l
	ld l, a
	adc h
	sub l
	ld h, a
	ld a, [hl]
	cp HF_ESCAPE
	jr nz, .got_token
	ld a, 1 ; shifts out after 8 bits
.escape
	sla c
	call z, HfRefill
	rla
	jr nc, .escape
	jr .character

.got_token
	sub HF_FIRST_LITERAL
	jr c, .multi
	add LOW(HfLiterals)
	ld l, a
	adc HIGH(HfLiterals)
	sub l
	ld h, a
	ld a, [hl]
.character
	call .save
	and a
	ret

.multi
	add HF_FIRST_LITERAL
	add a
	add LOW(HfStrings)
	ld l, a
	adc HIGH(HfStrings)
	sub l
	ld h, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call .save
	push hl
.last
	ld a, [hli]
	and a
	jr z, .got_last
	ld b, a
	jr .last
.got_last
	ld a, b
	pop hl
	scf
	ret

.save
	ld b, a
	ld a, e
	ldh [hHfSrcLo], a
	ld a, d
	ldh [hHfSrcHi], a
	ld a, c
	ldh [hHfBits], a
	ld a, b
	ret

INCLUDE "data/text/huffman_tables.asm"
