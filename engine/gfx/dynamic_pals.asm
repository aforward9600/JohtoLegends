; Dynamic overworld object palettes, after Johto Frontier (from Polished Crystal).
; Each object struct asks for a palette with OBJECT_PAL_INDEX (a PAL_OW_* constant).
; The eight OBJ palettes go to the palettes on screen; wLoadedObjPals records which
; one each holds. Palettes are reloaded in place when the time of day or the map's
; colors change, so objects keep their OBJ palette.

ClearSavedObjPals::
	ldh a, [rSVBK]
	push af
	ld a, BANK(wLoadedObjPals)
	ldh [rSVBK], a
	ld hl, wLoadedObjPals
	ld bc, NUM_OBJ_PALS
	ld a, -1
	call ByteFill
	xor a
	ld [wUsedObjectPals], a
	pop af
	ldh [rSVBK], a
	ret

CheckForUsedObjPals::
; Give every object struct's palette an OBJ palette, loading the missing ones.
	push hl
	push de
	push bc
	push af
	ldh a, [rSVBK]
	push af
	ld a, BANK(wPalFlags)
	ldh [rSVBK], a

	; First mark the palettes that are still loaded, so that they stay where they are,
	; then load the others into OBJ palettes that are not in use.
	xor a
	ld [wUsedObjectPals], a

	; Reserve the overworld weather's OBJ palette, so that no object gets it.
	; An object whose palette was there moves to another one.
	ld a, [wWeatherPalSlot]
	cp NUM_OBJ_PALS
	jr nc, .no_weather_pal
	ld c, a
	ld b, 0
	ld hl, wLoadedObjPals
	add hl, bc
	ld [hl], -1
	inc c
	xor a
	scf
.weather_bit ; a = 1 << slot
	rla
	dec c
	jr nz, .weather_bit
	ld [wUsedObjectPals], a
.no_weather_pal

	ld hl, wPalFlags
	set SCAN_OBJECTS_FIRST_F, [hl]
	call ScanObjectStructPals
	ld hl, wPalFlags
	res SCAN_OBJECTS_FIRST_F, [hl]
	call ScanObjectStructPals
	ld hl, wPalFlags
	res NO_DYN_PAL_APPLY_F, [hl]

	pop af
	ldh [rSVBK], a
	pop af
	pop bc
	pop de
	pop hl
	ret

ReloadObjPals::
; Reload each OBJ palette's palette for the current time of day and map colors,
; then load any that are missing, all into wOBPals1 only: the caller applies it.
	ldh a, [rSVBK]
	push af
	ld a, BANK(wPalFlags)
	ldh [rSVBK], a
	ld hl, wPalFlags
	set NO_DYN_PAL_APPLY_F, [hl]
	ld c, 0
.loop
	ld hl, wLoadedObjPals
	ld b, 0
	add hl, bc
	ld a, [hl]
	cp NUM_OW_PALS
	push bc
	call c, LoadObjPal
	pop bc
	inc c
	ld a, c
	cp NUM_OBJ_PALS
	jr c, .loop
	pop af
	ldh [rSVBK], a
	jr CheckForUsedObjPals ; NO_DYN_PAL_APPLY_F is still set

PinObjPal::
; Load PAL_OW_* palette e (below NUM_OBJ_PALS) into the OBJ palette of the same
; number, for effects whose OAM uses that OBJ palette. Call CheckForUsedObjPals
; after the effect: objects that had another palette there get an OBJ palette back.
	push hl
	push de
	push bc
	ld c, e
	ldh a, [rSVBK]
	push af
	ld a, BANK(wLoadedObjPals)
	ldh [rSVBK], a
	ld b, 0
	ld hl, wLoadedObjPals
	add hl, bc
	ld a, c
	ld [hl], a
	call LoadObjPal
	pop af
	ldh [rSVBK], a
	pop bc
	pop de
	pop hl
	ret

ScanObjectStructPals:
	ld de, wObjectStructs
	ld b, NUM_OBJECT_STRUCTS
.loop
	ld hl, OBJECT_SPRITE
	add hl, de
	ld a, [hl]
	and a
	jr z, .next
	ld hl, OBJECT_PAL_INDEX
	add hl, de
	ld a, [hl]
	and a
	jr nz, .got_pal
	; an object struct from an old save: its OBJ palette was its palette
	push hl
	ld hl, OBJECT_PALETTE
	add hl, de
	ld a, [hl]
	and PALETTE_MASK
	inc a
	pop hl
	ld [hl], a
.got_pal
	dec a ; PAL_NPC_* to PAL_OW_*
	call MarkUsedPal
	jr nc, .next
	; Point the object at its OBJ palette.
	ld c, a
	ld hl, OBJECT_PALETTE
	add hl, de
	ld a, [hl]
	and ~PALETTE_MASK
	or c
	ld [hl], a
.next
	ld hl, OBJECT_STRUCT_LENGTH
	add hl, de
	ld d, h
	ld e, l
	dec b
	jr nz, .loop
	ret

MarkUsedPal:
; Find or load palette a; return its OBJ palette in a, with carry.
; On the first scan, return no carry if it is not loaded.
	push hl
	push de
	push bc
	ld e, a
	ld hl, wLoadedObjPals
	ld c, 0
.find
	ld a, [hli]
	cp e
	jr z, .mark
	inc c
	ld a, c
	cp NUM_OBJ_PALS
	jr c, .find

	ld a, [wPalFlags]
	bit SCAN_OBJECTS_FIRST_F, a
	jr nz, .not_loaded

	; Take the first OBJ palette not in use; if all are, share the last one
	; that isn't the weather's.
	ld a, [wUsedObjectPals]
	ld c, -1
.free
	inc c
	srl a
	jr c, .free
	ld a, c
	cp NUM_OBJ_PALS
	jr c, .got_free
	ld c, NUM_OBJ_PALS - 1
	ld a, [wWeatherPalSlot]
	cp c
	jr nz, .got_free
	dec c
.got_free
	ld b, 0
	ld hl, wLoadedObjPals
	add hl, bc
	ld [hl], e
	ld a, e
	push bc
	call LoadObjPal
	pop bc

.mark
	ld a, 1
	ld b, c
	inc b
.shift
	dec b
	jr z, .shifted
	add a
	jr .shift
.shifted
	ld hl, wUsedObjectPals
	or [hl]
	ld [hl], a
	ld a, c
	scf
	jr .done

.not_loaded
	and a
.done
	pop bc
	pop de
	pop hl
	ret

LoadObjPal:
; Copy palette a into OBJ palette c of wOBPals1, tinted for the overworld
; weather, and of wOBPals2 unless NO_DYN_PAL_APPLY_F or HOLD_DYN_PAL_APPLY_F
; is set. WRAM bank 1 must be mapped.
	push bc
	push af
	call GetObjPalPointer
	pop af
	pop bc
	ld b, 0
	cp FIRST_COPY_BG_PAL
	jr nc, .got_tint ; copies of BG palettes already have the map's tint
	ld b, 1 << 7
.got_tint
	ld a, c
	add a
	add a
	add a
	ld e, a
	ld d, 0
	ld a, [wPalFlags]
	and (1 << NO_DYN_PAL_APPLY_F) | (1 << HOLD_DYN_PAL_APPLY_F)
	or b
	ld b, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOBPals1)
	ldh [rSVBK], a
	push hl
	ld hl, wOBPals1
	add hl, de
	ld d, h
	ld e, l
	pop hl
	push de
	call .copy
	pop hl ; the palette in wOBPals1
	bit 7, b
	jr z, .tinted
	push bc
	push hl
	ld d, h
	ld e, l
	ld c, 1
	farcall ApplyWeatherTint_DE
	pop hl
	pop bc
.tinted
	ld a, b
	and $ff ^ (1 << 7)
	jr nz, .done
	assert wOBPals2 - wOBPals1 == $80
	ld a, l
	add LOW(wOBPals2 - wOBPals1)
	ld e, a
	adc h
	sub e
	ld d, a
	call .copy
	ld a, TRUE
	ldh [hCGBPalUpdate], a
.done
	pop af
	ldh [rSVBK], a
	ret

.copy
	ld c, 1 palettes
.copy_loop
	ld a, [hli]
	ld [de], a
	inc de
	dec c
	jr nz, .copy_loop
	ret

GetObjPalPointer:
; Return in hl where palette a's colors are, for the map and time of day.
	cp FIRST_COPY_BG_PAL
	jr c, .not_copy_bg
	sub FIRST_COPY_BG_PAL
	ld de, wBGPals1 ; in the same WRAM bank as wOBPals1
	jr .got_index

.not_copy_bg
	ld b, a
	push bc
	call GetMapTimeOfDay
	pop bc
	bit IN_DARKNESS_F, a
	jr z, .not_dark
	ld a, [wStatusFlags]
	bit STATUSFLAGS_FLASH_F, a
	ld de, DarknessObjPals
	jr z, .got_table
.not_dark
	ld a, [wMapTileset]
	cp TILESET_UNDERGROUND
	ld de, UndergroundObjPals
	jr z, .got_table
	ld a, [wTimeOfDayPal]
	maskbits NUM_DAYTIMES
	swap a
	assert NUM_OW_TIME_OF_DAY_PALS == 16
	add b
	ld de, MapObjectPals
	jr .got_index
.got_table
	ld a, b
.got_index
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, de
	ret

MapObjectPals::
INCLUDE "gfx/overworld/npc_sprites.pal"
	assert @ - MapObjectPals == NUM_DAYTIMES * NUM_OW_TIME_OF_DAY_PALS palettes

DarknessObjPals:
INCLUDE "gfx/overworld/npc_sprites_darkness.pal"
	assert @ - DarknessObjPals == NUM_OW_TIME_OF_DAY_PALS palettes

UndergroundObjPals:
INCLUDE "gfx/overworld/npc_sprites_underground.pal"
	assert @ - UndergroundObjPals == NUM_OW_TIME_OF_DAY_PALS palettes
