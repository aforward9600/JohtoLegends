GetBaseData::
	push bc
	push de
	push hl
	ldh a, [hROMBank]
	push af

; Egg doesn't have BaseData
	ld a, [wCurSpecies]
	cp EGG
	jr z, .egg

; Get BaseData
	call GetPokemonIndexFromID
	ld a, [wBufferMonForm]
	call ApplyMonForm
	ld b, h
	ld c, l
	ld a, BANK(BaseData)
	ld hl, BaseData
	call LoadIndirectPointer
	; jr z, <some error handler>
	rst Bankswitch
	ld de, wCurBaseData
	ld bc, BASE_DATA_SIZE
	call CopyBytes
	jr .end

.egg
; ????
	ld de, UnknownEggPic

; Sprite dimensions
	ld b, $55 ; 5x5
	ld hl, wBasePicSize
	ld [hl], b

	ld hl, wBaseAbility1
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	ld a, e
	ld [hli], a
	ld [hl], d

.end
; Replace Pokedex # with species
	ld a, [wCurSpecies]
	ld [wBaseSpecies], a

	pop af
	rst Bankswitch
	pop hl
	pop de
	pop bc
	ret

if HIGH(TAUROS_P) != 0
	fail "ApplyMonForm assumes HIGH(TAUROS_P) == 0"
endc
if CAUGHT_FORM_1_MASK != %1000 || CAUGHT_FORM_2_MASK != %0100
	fail "ApplyMonForm assumes the form bits are bits 3 and 2"
endc

ApplyMonForm::
; in: hl = species index, a = byte holding the CAUGHT_FORM_*_MASK bits
; out: hl = the index of that form (unchanged unless Paldean Tauros)
; Preserves bc and de.
	push de
	ld e, a
	ld a, l
	sub LOW(TAUROS_P)
	or h
	ld a, e
	pop de
	ret nz
GetTaurosFormIndex::
; in: a = byte holding the CAUGHT_FORM_*_MASK bits
; out: hl = the index of that Paldean Tauros form. Preserves bc and de.
	and CAUGHT_FORM_1_MASK | CAUGHT_FORM_2_MASK
	rrca ; word offset: 0 plain, 2 water, 4 fire, 6 both (fire)
	add LOW(TaurosFormIndexes)
	ld l, a
	adc HIGH(TaurosFormIndexes)
	sub l
	ld h, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ret

TaurosFormIndexes:
	dw TAUROS_P, TAUROS_P_WATER, TAUROS_P_FIRE, TAUROS_P_FIRE

GetCurNick::
	ld a, [wCurPartyMon]
	ld hl, wPartyMonNicknames

GetNick::
; Get nickname a from list hl.

	push hl
	push bc

	call SkipNames
	ld de, wStringBuffer1

	push de
	ld bc, MON_NAME_LENGTH
	call CopyBytes
	pop de

	callfar CorrectNickErrors

	pop bc
	pop hl
	ret

GetAbility::
; 'hl' contains the target personality to check (ability and form)
; 'c' contains the target species
; returns ability in a
; preserves curspecies and base data
	push bc
	push de
	push hl
	ld a, c
	call GetPokemonIndexFromID
	ld b, h
	ld c, l
	pop hl
	push hl
	ld a, [hl]

	; Assumes this returns z for ability 1.
	and CAUGHT_ABILITY_MASK
	ld de, BASE_ABILITY1
	jr z, .ability_1
	cp 2
	jr nc, .Ability3
	ld de, BASE_ABILITY2
	jr .ability_1
.Ability3
	ld de, BASE_ABILITY3
.ability_1

	ld a, BANK(BaseData)
	ld hl, BaseData
	call LoadIndirectPointer
	add hl, de
	call GetFarByte
	pop hl
	pop de
	pop bc
	ret

GetLeadAbility::
; Returns ability of lead mon unless it's an Egg. Used for field
; abilities
	ld a, [wPartyMon1Species]
	call IsAPokemon
	jr nc, .valid_mon
	xor a
	ret

.valid_mon
	push hl
	ld hl, wPartyMon1CaughtAbility
	ld c, a
	call GetAbility
	pop hl
	ret
