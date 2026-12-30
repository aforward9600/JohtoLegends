GetEmote2bpp:
	ld a, $1
	ldh [rVBK], a
	call Get2bpp
	xor a
	ldh [rVBK], a
	ret

_ReplaceKrisSprite::
	call GetPlayerSprite
	ldh [hUsedSpriteIndex], a
	xor a ; the player's slot
	ldh [hUsedSpriteTile], a
	ld hl, wSpriteFlags
	res 5, [hl]
	jp GetUsedSprite

Function14146: ; mobile
	ld hl, wSpriteFlags
	ld a, [hl]
	push af
	res 7, [hl]
	set 6, [hl]
	call LoadUsedSpritesGFX
	pop af
	ld [wSpriteFlags], a
	ret

Function14157: ; mobile
	ld hl, wSpriteFlags
	ld a, [hl]
	push af
	set 7, [hl]
	res 6, [hl]
	call LoadUsedSpritesGFX
	pop af
	ld [wSpriteFlags], a
	ret

RefreshSprites::
	call GetPlayerSprite
	; fallthrough

LoadUsedSpritesGFX:
	ld a, MAPCALLBACK_SPRITES
	call RunMapCallback
	call ReloadObjectSprites
.LoadMiscTiles:
	ld a, [wSpriteFlags]
	bit 6, a
	ret nz

	ld c, EMOTE_SHADOW
	farcall LoadEmote
	call GetMapEnvironment
	call CheckOutdoorMap
	jr z, .outdoor
	ld c, EMOTE_BOULDER_DUST
	farcall LoadEmote
	jr .weather
.outdoor
	ld c, EMOTE_GRASS_RUSTLE
	farcall LoadEmote
	ld c, EMOTE_PUDDLE_SPLASH
	farcall LoadEmote
	ld c, EMOTE_SAND
	farcall LoadEmote
.weather
	farcall LoadWeatherGraphics
	ret

ReloadObjectSprites:
; Reload every map object's sprite into its object struct's VRAM slot.
	ldh a, [hObjectStructIndexBuffer]
	push af
	ld hl, wObjectStructs
	xor a
.loop
	ldh [hObjectStructIndexBuffer], a
	push hl
	ld a, [hl] ; OBJECT_SPRITE
	and a
	jr z, .next
	; Emotes, shadows and other temporary objects have no slot of their own.
	assert OBJECT_MAP_OBJECT_INDEX == OBJECT_SPRITE + 1
	inc hl
	ld a, [hli]
	inc a ; cp -1
	jr z, .next
	dec hl
	dec hl
	ld a, [hl]
	call GetSpriteVTile
	assert OBJECT_SPRITE_TILE == OBJECT_SPRITE + 2
	inc hl
	inc hl
	ld [hl], a
.next
	pop hl
	ld de, OBJECT_STRUCT_LENGTH
	add hl, de
	ldh a, [hObjectStructIndexBuffer]
	inc a
	cp NUM_OBJECT_STRUCTS
	jr nz, .loop
	pop af
	ldh [hObjectStructIndexBuffer], a
	ret

GetPlayerSprite:
; Get Chris or Kris's sprite.
	ld hl, ChrisStateSprites
	ld a, [wPlayerSpriteSetupFlags]
	bit PLAYERSPRITESETUP_FEMALE_TO_MALE_F, a
	jr nz, .go
	ld a, [wPlayerGender]
	bit PLAYERGENDER_FEMALE_F, a
	jr z, .go
	ld hl, KrisStateSprites

.go
	ld a, [wPlayerState]
	ld c, a
.loop
	ld a, [hli]
	cp c
	jr z, .good
	inc hl
	cp -1
	jr nz, .loop

; Any player state not in the array defaults to Chris's sprite.
	xor a ; ld a, PLAYER_NORMAL
	ld [wPlayerState], a
	ld a, SPRITE_CHRIS
	jr .finish

.good
	ld a, [hl]

.finish
	ld [wPlayerSprite], a
	ld [wPlayerObjectSprite], a
	ret

INCLUDE "data/sprites/player_sprites.asm"

SafeGetSprite:
	push hl
	call GetSprite
	pop hl
	ret

GetSprite:
	call GetMonSprite
	ret c

	ld hl, OverworldSprites + SPRITEDATA_ADDR
	dec a
	ld c, a
	ld b, 0
	ld a, NUM_SPRITEDATA_FIELDS
	call AddNTimes
	; load the address into de
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	; load the length into c
	ld a, [hli]
	swap a
	ld c, a
	; load the sprite bank into both b and h
	ld b, [hl]
	ld a, [hli]
	; load the sprite type into l
	ld l, [hl]
	ld h, a
	ret

GetMonSprite:
; Return carry if a monster sprite was loaded.

	cp SPRITE_POKEMON
	jr c, .Normal
	cp SPRITE_DAY_CARE_MON_1
	jr z, .BreedMon1
	cp SPRITE_DAY_CARE_MON_2
	jr z, .BreedMon2
	cp SPRITE_VARS
	jr nc, .Variable
	jr .Icon

.Normal:
	and a
	ret

.Icon:
	sub SPRITE_POKEMON
	ld e, a
	ld d, 0
	ld hl, SpriteMons
	add hl, de
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call GetPokemonIDFromIndex
	jr .Mon

.BreedMon1
	ld a, [wBreedMon1Species]
	jr .Mon

.BreedMon2
	ld a, [wBreedMon2Species]

.Mon:
	ld e, a
	and a
	jr z, .NoBreedmon

	farcall LoadOverworldMonIcon

	ld l, 1
	ld h, 0
	scf
	ret

.Variable:
	sub SPRITE_VARS
	ld e, a
	ld d, 0
	ld hl, wVariableSprites
	add hl, de
	ld a, [hl]
	and a
	jp nz, GetMonSprite

.NoBreedmon:
	ld a, 1
	ld l, 1
	ld h, 0
	and a
	ret

_DoesSpriteHaveFacings::
; Checks to see whether we can apply a facing to a sprite.
; Returns carry unless the sprite is a Pokemon or a Still Sprite.
	cp SPRITE_POKEMON
	jr nc, .only_down

	push hl
	push bc
	ld hl, OverworldSprites + SPRITEDATA_TYPE
	dec a
	ld c, a
	ld b, 0
	ld a, NUM_SPRITEDATA_FIELDS
	call AddNTimes
	ld a, [hl]
	pop bc
	pop hl
	cp STILL_SPRITE
	jr nz, .only_down
	scf
	ret

.only_down
	and a
	ret

_GetSpritePalette::
	ld a, c
	call GetMonSprite
	jr c, .is_pokemon

	ld hl, OverworldSprites + SPRITEDATA_PALETTE
	dec a
	ld c, a
	ld b, 0
	ld a, NUM_SPRITEDATA_FIELDS
	call AddNTimes
	ld c, [hl]
	ret

.is_pokemon
	xor a
	ld c, a
	ret

GetUsedSprite::
; Load sprite [hUsedSpriteIndex] to tile unit [hUsedSpriteTile]:
; VRAM bank 0 if bit 5 of wSpriteFlags is set, else bank 1.
	ldh a, [hUsedSpriteIndex]
	call SafeGetSprite
	call .GetTileAddr
; A 12-tile sprite whose two halves both get copied lies contiguously in
; ROM and VRAM: copy it as one 24-tile request (two frames, see .CopyToVram).
	ld a, c
	cp 12
	jr nz, .separate
	ld a, [wSpriteFlags]
	and (1 << 7) | (1 << 6)
	jr nz, .separate
	ldh a, [hUsedSpriteIndex]
	call _DoesSpriteHaveFacings
	jr c, .separate
	ld c, 2 * 12
	jr .CopyToVram

.separate
	push hl
	push de
	push bc
	ld a, [wSpriteFlags]
	bit 7, a
	jr nz, .skip
	call .CopyToVram

.skip
	pop bc
	ld l, c ; Gets the Length attribute of the overworld_sprite struct.
	ld h, $0
rept 4
	add hl, hl
endr
	pop de ; Retrieves the GFX pointer attribute from the overworld_sprite struct.
	add hl, de
	ld d, h
	ld e, l ; DE contains the number of bytes to copy.
	pop hl ; HL contains the tile address in VRAM (target for the copy).

	ld a, [wSpriteFlags]
	bit 6, a
	ret nz

	ldh a, [hUsedSpriteIndex]
	call _DoesSpriteHaveFacings
	ret c

	push bc
	ld bc, 12 tiles
	add hl, bc
	pop bc
	jr .CopyToVram

.GetTileAddr:
; Return the address of tile (a) in (hl).
	ldh a, [hUsedSpriteTile]
	add a
	add a
	ld l, a
	ld h, 0
rept 4
	add hl, hl
endr
	ld a, l
	add LOW(vTiles0)
	ld l, a
	ld a, h
	adc HIGH(vTiles0)
	ld h, a
	ret

.CopyToVram:
	ldh a, [rVBK]
	push af
	ld a, [wSpriteFlags]
	bit 5, a
	ld a, $1
	jr z, .bankswitch
	ld a, $0

.bankswitch
	ldh [rVBK], a
	; The merged 24-tile copy is served 16 tiles per VBlank, two frames
	; (double speed leaves time; 12 would cost an extra empty frame in
	; Request2bpp's loop); everything else keeps Request2bpp's 8.
	ld a, c
	cp 2 * 12
	jr nz, .default_rate
	ldh a, [rLCDC]
	bit rLCDC_ENABLE, a
	jr z, .default_rate
	ld a, 16
	call Request2bppAtRate
	jr .restore_vbk

.default_rate
	call Get2bpp
.restore_vbk
	pop af
	ldh [rVBK], a
	ret

LoadEmote::
; Get the address of the pointer to emote c.
	ld a, c
	ld bc, 6 ; sizeof(emote)
	ld hl, Emotes
	call AddNTimes
; Load the emote address into de
	ld e, [hl]
	inc hl
	ld d, [hl]
; load the length of the emote (in tiles) into c
	inc hl
	ld c, [hl]
	swap c
; load the emote pointer bank into b
	inc hl
	ld b, [hl]
; load the VRAM destination into hl
	inc hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
; if the emote has a length of 0, do not proceed (error handling)
	ld a, c
	and a
	ret z
	jp GetEmote2bpp

INCLUDE "data/sprites/emotes.asm"

INCLUDE "data/sprites/sprite_mons.asm"

INCLUDE "data/sprites/sprites.asm"
