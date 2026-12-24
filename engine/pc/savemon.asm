; Conversion between party_struct and savemon_struct (stored Pokémon).
; Based on newbox from Polished Crystal and CrystalShireEngine.

; wEncodedBufferMon shares its memory with wBufferMon.

EncodeBufferMon:
; Encodes wBufferMon, its nickname and its OT in-place to wEncodedBufferMon.
	; Medium slow mons have negative experience at level 1. Use 0 instead, or
	; the sign would be mistaken for the egg flag.
	ld hl, wBufferMonExp
	bit SAVEMON_EGG_F, [hl]
	jr z, .valid_exp
	xor a
	ld [hli], a
	ld [hli], a
	ld [hld], a
	dec hl
.valid_exp
	ld a, [wBufferMonAltSpecies]
	cp EGG
	jr nz, .not_egg
	set SAVEMON_EGG_F, [hl]
.not_egg

	; Convert species to 16 bit. The high byte is written later.
	ld a, [wBufferMonSpecies]
	call GetPokemonIndexFromID
	ld a, l
	ld [wBufferMonSpecies], a
	push hl

	; Convert moves to 16 bit, replacing current PP with the high bytes.
	ld hl, wBufferMonMoves
	ld de, wBufferMonPP
	ld b, NUM_MOVES
.moves_loop
	push hl
	ld a, [hl]
	call GetMoveIndexFromID
	ld a, [de]
	and PP_UP_MASK
	or h
	ld [de], a
	ld a, l
	pop hl
	ld [hli], a
	inc de
	dec b
	jr nz, .moves_loop

	; Close the unused gap before DVs.
	ld hl, wBufferMonDVs
	ld de, wEncodedBufferMon + SAVEMON_DVS
	ld bc, SAVEMON_SPECIES_HIGH - SAVEMON_DVS
	call CopyBytes
	pop af ; high byte of species
	ld [de], a
	inc de

	ld hl, wBufferMonNick
	ld b, MON_NAME_LENGTH - 1
	call EncodeBufferMonName
	ld hl, wBufferMonOT
	ld b, PLAYER_NAME_LENGTH - 1
	call EncodeBufferMonName
	; fallthrough

ChecksumBufferMon:
; Writes the checksum of wEncodedBufferMon to the high bits of its name bytes.
; Returns z if an identical checksum was already there.
	call .Calculate
	ld d, h
	ld e, l

	; There are more name bytes than checksum bits. The rest must be zero.
	ld hl, wEncodedBufferMon + SAVEMON_NICKNAME
	lb bc, 0, SAVEMON_STRUCT_LENGTH - SAVEMON_NICKNAME
.write_loop
	ld a, [hl]
	and %01111111
	sla e
	rl d
	jr nc, .bit_clear
	or %10000000
.bit_clear
	cp [hl]
	ld [hli], a
	jr z, .identical
	inc b
.identical
	dec c
	jr nz, .write_loop
	ld a, b
	and a
	ret

.Calculate:
; Returns a 16-bit checksum in hl: a running sum of the running sum in bc, so
; that swapped bytes are noticed. They start out nonzero to ensure that blank
; data isn't valid.
	ld de, wEncodedBufferMon
	ld bc, 127
	ld h, b
	ld l, c
	ld a, SAVEMON_STRUCT_LENGTH
.sum_loop
	push af
	cp SAVEMON_STRUCT_LENGTH - SAVEMON_NICKNAME + 1
	ld a, [de]
	jr nc, .got_byte
	and %01111111 ; leave out the checksum itself
.got_byte
	inc de
	add c
	ld c, a
	adc b
	sub c
	ld b, a
	add hl, bc
	pop af
	dec a
	jr nz, .sum_loop
	ret

EncodeBufferMonName:
; Writes b characters from hl to de as 7-bit characters.
	ld a, [hli]
	ld c, SAVEMON_SPACE
	cp " "
	jr z, .replace
	ld c, SAVEMON_END
	cp "@"
	jr z, .replace
	and a
	jr nz, .got_char
	ld c, SAVEMON_NULL
.replace
	ld a, c
.got_char
	and %01111111
	ld [de], a
	inc de
	dec b
	jr nz, EncodeBufferMonName
	ret

DecodeBufferMon:
; Decodes wEncodedBufferMon in-place to wBufferMon, its nickname and its OT.
; Returns nz. Sets carry, and loads a Bad Egg, if the checksum was invalid.
	call ChecksumBufferMon
	jp nz, LoadBadEgg

	; Move everything past the first part of the struct out of the way.
	ld hl, wEncodedBufferMon + SAVEMON_NICKNAME
	ld de, wBufferMonNick
	lb bc, 1, MON_NAME_LENGTH - 1
	call DecodeBufferMonName
	ld de, wBufferMonOT
	lb bc, NAME_LENGTH - (PLAYER_NAME_LENGTH - 1), PLAYER_NAME_LENGTH - 1
	call DecodeBufferMonName
	ld a, [wEncodedBufferMon + SAVEMON_SPECIES_HIGH]
	push af
	ld hl, wEncodedBufferMon + SAVEMON_LEVEL
	ld de, wBufferMonLevel
	ld b, SAVEMON_LEVEL - SAVEMON_DVS + 1
.copy_loop
	ld a, [hld]
	ld [de], a
	dec de
	dec b
	jr nz, .copy_loop
	xor a
	ld [wBufferMonPadding2], a
	ld [wBufferMonPadding2 + 1], a

	; Convert species to 8 bit.
	pop hl ; h = high byte
	ld a, [wBufferMonSpecies]
	ld l, a
	call GetPokemonIDFromIndex
	ld [wBufferMonSpecies], a
	ld hl, wBufferMonExp
	bit SAVEMON_EGG_F, [hl]
	jr z, .got_alt_species
	res SAVEMON_EGG_F, [hl]
	ld a, EGG
.got_alt_species
	ld [wBufferMonAltSpecies], a

	; Convert moves to 8 bit, leaving just PP Ups in the PP bytes.
	ld hl, wBufferMonMoves
	ld de, wBufferMonPP
	ld b, NUM_MOVES
.moves_loop
	push hl
	ld l, [hl]
	ld a, [de]
	and PP_MASK
	ld h, a
	call GetMoveIDFromIndex
	pop hl
	ld [hli], a
	ld a, [de]
	and PP_UP_MASK
	ld [de], a
	inc de
	dec b
	jr nz, .moves_loop
	; fallthrough

SetBufferMonData:
; Sets the data in wBufferMon that isn't stored. Returns nz and no carry.
	; This is needed for the base stats of Paldean Tauros.
	ld a, [wBufferMonCaughtTime]
	ld [wBufferMonForm], a
	ld a, [wBufferMonSpecies]
	ld [wCurSpecies], a
	call GetBaseData

	ld a, [wBufferMonLevel]
	ld [wCurPartyLevel], a
	ld b, TRUE
	ld hl, wBufferMonEVs - 1
	ld de, wBufferMonMaxHP
	predef CalcMonStats

	xor a
	ld [wBufferMonStatus], a
	ld [wBufferMonUnused], a

	; Eggs have 0 HP.
	ld hl, wBufferMonHP
	ld [hli], a
	ld [hld], a
	ld a, [wBufferMonAltSpecies]
	cp EGG
	jr z, .hp_done
	ld a, [wBufferMonMaxHP]
	ld [hli], a
	ld a, [wBufferMonMaxHP + 1]
	ld [hl], a
.hp_done

	; Restore PP to its maximum (see ComputeMaxPP).
	ld hl, wBufferMonMoves
	ld de, wBufferMonPP
	ld b, NUM_MOVES
.pp_loop
	push bc
	ld a, [hli]
	and a
	jr z, .got_pp
	push hl
	ld l, a
	ld a, MOVE_PP
	call GetMoveAttribute
	ld b, a
	ld c, -1
.divide_loop
	inc c
	sub 5
	jr nc, .divide_loop
	ld a, c
	cp 8
	jr c, .got_bonus
	ld c, 7
.got_bonus
	ld a, [de]
	and PP_UP_MASK
	ld h, a
	rlca
	rlca
	ld l, a
	ld a, b
	inc l
	jr .handle_loop
.bonus_loop
	add c
.handle_loop
	dec l
	jr nz, .bonus_loop
	or h
	pop hl
.got_pp
	ld [de], a
	inc de
	pop bc
	dec b
	jr nz, .pp_loop
	or 1
	ret

DecodeBufferMonName:
; Writes c characters from hl to de, then b string terminators.
	ld a, [hli]
	or %10000000
	cp SAVEMON_SPACE
	jr nz, .not_space
	ld a, " "
.not_space
	cp SAVEMON_END
	jr nz, .not_end
	ld a, "@"
.not_end
	cp SAVEMON_NULL
	jr nz, .not_null
	xor a
.not_null
	ld [de], a
	inc de
	dec c
	jr nz, DecodeBufferMonName
	ld a, "@"
.terminator_loop
	ld [de], a
	inc de
	dec b
	jr nz, .terminator_loop
	ret

LoadBadEgg:
; Failsafe for corrupted data, which might otherwise crash the game while SRAM
; is open.
	ld hl, wBufferMon
	ld bc, PARTYMON_STRUCT_LENGTH
	xor a
	call ByteFill
	ld hl, .Names
	ld de, wBufferMonNick
	ld bc, MON_NAME_LENGTH + NAME_LENGTH
	call CopyBytes
	ld hl, BULBASAUR
	call GetPokemonIDFromIndex
	ld [wBufferMonSpecies], a
	ld hl, POUND
	call GetMoveIDFromIndex
	ld [wBufferMonMoves], a
	ld a, CAUGHT_ABILITY_1_MASK
	ld [wBufferMonCaughtAbility], a
	ld a, 255 ; egg cycles
	ld [wBufferMonHappiness], a
	ld a, EGG_LEVEL
	ld [wBufferMonLevel], a
	ld a, EGG
	ld [wBufferMonAltSpecies], a
	call SetBufferMonData
	scf
	ret

.Names:
if DEF(_FRENCH)
	db "MAUV. OEUF@"
else
	db "BAD EGG@@@@"
endc
	db "?@@@@@@@@@@"
