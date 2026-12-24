; Overworld weather, ported from Johto Frontier (code by vulcandth, sprites
; by SourApple): rain, snow, sandstorm and cherry blossom particles, palette
; tints, fades between map connections, rain lightning, and the map weather
; table with its ten-minute reroll.
;
; Particles use free OAM entries from the end, so map objects keep priority,
; and an OBJ palette that dynamic_pals.asm reserves for them.

; Map weather

; Weather is rolled from MapWeatherTable on a new outdoor map and every ten
; minutes spent on it; building visits keep the outdoor roll. Maps not in
; the table are clear.
MapWeatherTable:
; map group, map, then two weather lists: morning/day and evening/night,
; each ended by -1. All of a list's weathers are equally likely, and a
; multi-weather list follows the weather chain (see ChainMapWeather).
	db GROUP_ROUTE_43, MAP_ROUTE_43
	db WEATHER_RAIN, -1
	db WEATHER_RAIN, -1
	db GROUP_LAKE_OF_RAGE, MAP_LAKE_OF_RAGE
	db WEATHER_RAIN, -1
	db WEATHER_RAIN, -1
	db GROUP_CHERRYGROVE_CITY, MAP_CHERRYGROVE_CITY
	db WEATHER_CHERRY_BLOSSOMS, -1
	db WEATHER_CHERRY_BLOSSOMS, -1
	db GROUP_ROUTE_44, MAP_ROUTE_44
	db WEATHER_HAIL, -1
	db WEATHER_HAIL, -1
	db GROUP_MAHOGANY_TOWN, MAP_MAHOGANY_TOWN
	db WEATHER_HAIL, -1
	db WEATHER_HAIL, -1
	db GROUP_BELLCHIME_PATH, MAP_MT_SILVER_SUMMIT
	db WEATHER_HAIL, -1
	db WEATHER_HAIL, -1
	db GROUP_BELLCHIME_PATH, MAP_SILVER_CAVE_SUMMIT_OUTSIDE
	db WEATHER_HAIL, -1
	db WEATHER_HAIL, -1
	db -1 ; end

HandleMapDefaultWeather::
; only walking arrivals (doors, gates, connections) keep the weather chain
	ldh a, [hMapEntryMethod]
	cp MAPSETUP_DOOR
	jr z, .walked
	cp MAPSETUP_CONNECTION
	jr z, .walked
	ld hl, wWeatherChain
	set WEATHER_CHAIN_NOT_WALKED_F, [hl]
.walked
	call GetMapEnvironment
	cp ROUTE
	jr z, .outdoor
	cp TOWN
	jr z, .outdoor
; buildings are clear; the outdoor weather is remembered for when you
; head back outside. Leaving a cave breaks the chain.
	cp CAVE
	jr nz, .indoor
	ld hl, wWeatherChain
	set WEATHER_CHAIN_NOT_WALKED_F, [hl]
.indoor
	xor a ; WEATHER_NONE
	jr .done

.outdoor
; re-roll only on a different outdoor map than the last one, so the
; weather is stable across a building visit
	ld a, [wMapGroup]
	ld hl, wLastWeatherMapGroup
	cp [hl]
	jr nz, .roll
	ld a, [wMapNumber]
	ld hl, wLastWeatherMapNumber
	cp [hl]
	jr z, .same_map
.roll
	ld a, [wMapGroup]
	ld [wLastWeatherMapGroup], a
	ld a, [wMapNumber]
	ld [wLastWeatherMapNumber], a
	ld hl, wWeatherChain
	set WEATHER_CHAIN_ROLLING_F, [hl]
	call RollMapWeather
	xor a ; a fresh roll restarts the chain
	ld [wWeatherChain], a
	call RestartWeatherReroll
.same_map
	call GetGroupWeather
.done
	ld [wFieldWeather], a
	ret

RestartWeatherReroll:
	ld a, LOW(WEATHER_REROLL_SECONDS)
	ld [wWeatherRerollSeconds], a
	ld a, HIGH(WEATHER_REROLL_SECONDS)
	ld [wWeatherRerollSeconds + 1], a
	ret

RollMapWeather:
; Roll the current map's weather into wGroupWeather.
	call GetTableMapWeather
	jr c, .got_weather
	xor a ; WEATHER_NONE
.got_weather
	cp WEATHER_SUN
	jr nz, .save
	ld a, [wTimeOfDay]
	cp NITE_F
	ld a, WEATHER_SUN
	jr c, .save
	xor a ; no sun in the evening or at night
.save
	ld [wGroupWeather], a
	ret

GetGroupWeather:
; Stored sun clears in the evening and at night, including after building
; visits, so the weather never jumps straight from sun to another weather.
	ld a, [wGroupWeather]
	cp WEATHER_SUN
	ret nz
	ld a, [wTimeOfDay]
	cp NITE_F
	ld a, WEATHER_SUN
	ret c
	xor a ; WEATHER_NONE
	ld [wGroupWeather], a
	ret

GetTableMapWeather:
; Pick the current map's weather from MapWeatherTable for the time of day.
; Return it in a with carry, or nc if the map isn't in the table.
	ld hl, MapWeatherTable
.find_map
	ld a, [hli]
	cp -1
	jr z, .not_listed
	ld b, a
	ld a, [hli]
	ld c, a
	ld a, [wMapGroup]
	cp b
	jr nz, .next_map
	ld a, [wMapNumber]
	cp c
	jr z, .found
.next_map
	call .SkipList ; morning/day
	call .SkipList ; evening/night
	jr .find_map

.not_listed
	and a
	ret

.found
	ld a, [wTimeOfDay]
	cp NITE_F
	call nc, .SkipList ; evening/night list
	push hl
	ld c, 0
.count
	ld a, [hli]
	cp -1
	jr z, .counted
	inc c
	jr .count

.counted
	pop hl
; a single-weather list is fixed and ignores the weather chain
	ld a, c
	dec a
	jr z, .roll
	push hl
	push bc
	call ChainMapWeather
	pop bc
	pop hl
	ret c
.roll
	call Random
.modulo
	sub c
	jr nc, .modulo
	add c
	ld e, a
	ld d, 0
	add hl, de
	ld a, [hl]
	scf
	ret

.SkipList:
	ld a, [hli]
	cp -1
	jr nz, .SkipList
	ret

ChainMapWeather:
; Arriving on foot or rerolling in place from any weather: 50% the same
; weather if the -1-terminated list at hl has it (and sun only before
; evening), otherwise clear. Return it in a with carry, or nc to roll.
	ld a, [wWeatherChain]
	cp 1 << WEATHER_CHAIN_ROLLING_F
	jr nz, .no_chain
	ld a, [wGroupWeather]
	and a ; WEATHER_NONE: roll normally
	ret z
	ld b, a
	call Random
	cp 50 percent
	jr nc, .clear
	ld a, b
	cp WEATHER_SUN
	jr nz, .find
	ld a, [wTimeOfDay]
	cp NITE_F
	jr nc, .clear
.find
	ld a, [hli]
	cp -1
	jr z, .clear
	cp b
	jr nz, .find
	scf
	ret

.clear
	xor a ; WEATHER_NONE
	scf
	ret

.no_chain
	and a
	ret

RerollMapWeather:
; the ten-minute reroll keeps the weather chain: the weather stays or clears
	ld a, 1 << WEATHER_CHAIN_ROLLING_F
	ld [wWeatherChain], a
	call RollMapWeather
	xor a
	ld [wWeatherChain], a
	call GetGroupWeather
	ld b, a
	ld a, [wFieldWeather]
	cp b
	jr z, .restart
	push bc
	call SaveWeatherFadeSource
	pop bc
	ld a, b
	ld [wFieldWeather], a
	call SetCurrentWeather
	call SelectWeatherObjPalette
	farcall LoadMapPals
	call MapConnWeatherFade
.restart
	jp RestartWeatherReroll

ClearSunAtNight::
; Sun ends when evening or night arrives, however it was set.
	ld a, [wFieldWeather]
	cp WEATHER_SUN
	ret nz
	ld a, [wTimeOfDay]
	cp NITE_F
	ret c
	call RollMapWeather
	ld a, [wGroupWeather]
	ld [wFieldWeather], a
	call SetCurrentWeather
	call SelectWeatherObjPalette
	; the map palettes still have the sun tint; make the palette change
	; reload them
	ld a, $ff
	ld [wTimeOfDayPal], a
	ret

; Overworld frame

UpdateOverworldWeatherFrame::
	call CheckWeatherReroll
	call DoOverworldWeather
	jp WeatherFadeStep

CheckWeatherReroll:
	ld a, [wWeatherRerollSeconds + 1]
	ld hl, wWeatherRerollSeconds
	or [hl]
	ret nz
	ld a, [wScriptRunning]
	and a
	ret nz
	ld a, [wWeatherFlags]
	and (1 << WEATHER_PAUSED_F) | (1 << WEATHER_FADE_ACTIVE_F)
	ret nz
	ld a, [wEnvironment]
	cp ROUTE
	jr z, RerollMapWeather
	cp TOWN
	ret nz
	jr RerollMapWeather

DoOverworldWeather:
	; "Weather" Off: nothing falls (the options menu that turned it off
	; left the overworld, which cleared the particles)
	ld a, [wOptions2]
	bit OW_WEATHER_OFF_F, a
	jr z, .effects_on
	xor a
	ld [wOverworldWeatherCooldown], a
.effects_on
	call GetActiveOverworldWeather
	ld b, a
	ld a, [wOverworldWeatherCooldown]
	or b
	ret z ; no weather and nothing left falling

	call ClearReservedWeatherSprites

	ld hl, wWeatherFlags
	bit WEATHER_PAUSED_F, [hl]
	jr nz, .done

	; Run weather at 30 fps.
	ld a, [wOverworldWeatherTimer]
	and 1
	jr z, .done

	; Starting a step redraws the map, and that plus a weather tick in the
	; same frame doesn't fit: the walk stutters. When the next frame will
	; probably start a step (the player just finished one, or is standing
	; with the d-pad held), skip this frame without advancing the timer so
	; the tick runs on the next frame instead. Never skip twice in a row,
	; or the weather would freeze while walking into a wall.
	bit WEATHER_SKIPPED_FRAME_F, [hl]
	res WEATHER_SKIPPED_FRAME_F, [hl]
	jr nz, .no_skip
	ld a, [wPlayerStepFlags]
	bit PLAYERSTEP_STOP_F, a
	jr nz, .skip
	and a
	jr nz, .no_skip
	ldh a, [hJoyDown]
	and D_PAD
	jr z, .no_skip
.skip
	set WEATHER_SKIPPED_FRAME_F, [hl]
	ret

.no_skip
	ld a, [wWeatherPalSlot]
	cp NUM_OBJ_PALS
	jr nc, .no_palette

	call EnsureWeatherObjectPalette

	ld a, [wOverworldWeatherCooldown]
	and a
	jr nz, .on_cooldown

	call GetOverworldWeatherType
	ld hl, .SpawnAndFall
	rst JumpTable
	jr .done

.on_cooldown
	; Let the old particles finish falling.
	dec a
	ld [wOverworldWeatherCooldown], a
	jr z, .cooldown_over
	ld a, [wPreviousFieldWeather]
	call TranslateFieldWeatherToOverworld
	ld hl, .FallOnly
	rst JumpTable
	jr .done

.cooldown_over
	call ClearWeatherSprites
	ld a, [wFieldWeather]
	ld [wPreviousFieldWeather], a
	call LoadWeatherGraphics
	call EnsureWeatherObjectPalette
	jr .done

.no_palette
	; The allocator already cleared the old particles. Take an OBJ palette
	; if one is free now (e.g. "Weather" was just turned back On).
	call SelectWeatherObjPalette
	ld a, [wWeatherPalSlot]
	cp NUM_OBJ_PALS
	jr nc, .still_no_palette
	farcall CheckForUsedObjPals
	call LoadWeatherGraphics
.still_no_palette
	ld a, [wFieldWeather]
	ld [wPreviousFieldWeather], a
	xor a
	ld [wOverworldWeatherCooldown], a

.done
	ld hl, wOverworldWeatherTimer
	inc [hl]
	ret

.SpawnAndFall:
; entries correspond to OVERWORLD_WEATHER_* constants
	dw DoNothingWeather
	dw DoOverworldRain
	dw DoOverworldSnow
	dw DoOverworldSandstorm
	dw DoOverworldCherryBlossoms

.FallOnly:
; entries correspond to OVERWORLD_WEATHER_* constants
	dw DoNothingWeather
	dw DoRainFall
	dw DoSnowFall
	dw DoSandFall
	dw DoCherryBlossomFall

DoNothingWeather:
	ret

GetActiveOverworldWeather:
; Return the OVERWORLD_WEATHER_* now falling (the previous weather during
; the cooldown), with nz if there is one.
	ld a, [wOptions2]
	bit OW_WEATHER_OFF_F, a
	jr nz, NoOverworldWeather
	ld a, [wOverworldWeatherCooldown]
	and a
	ld a, [wPreviousFieldWeather]
	jr nz, TranslateFieldWeatherToOverworld
	; fallthrough

GetOverworldWeatherType:
; No particles while "Weather" is Off.
	ld a, [wOptions2]
	bit OW_WEATHER_OFF_F, a
	jr nz, NoOverworldWeather
	ld a, [wFieldWeather]
	; fallthrough

TranslateFieldWeatherToOverworld:
	cp WEATHER_CHERRY_BLOSSOMS
	jr z, .blossoms
	cp WEATHER_HAIL + 1
	jr nc, NoOverworldWeather
	push hl
	push de
	ld e, a
	ld d, 0
	ld hl, .FieldWeatherTypes
	add hl, de
	ld a, [hl]
	pop de
	pop hl
	and a
	ret

.blossoms
	ld a, OVERWORLD_WEATHER_CHERRY_BLOSSOMS
	and a ; nz
	ret

.FieldWeatherTypes:
; entries correspond to WEATHER_* constants
	db OVERWORLD_WEATHER_NONE      ; WEATHER_NONE
	db OVERWORLD_WEATHER_RAIN      ; WEATHER_RAIN
	db OVERWORLD_WEATHER_NONE      ; WEATHER_SUN
	db OVERWORLD_WEATHER_SANDSTORM ; WEATHER_SANDSTORM
	db OVERWORLD_WEATHER_SNOW      ; WEATHER_HAIL

NoOverworldWeather:
	xor a ; OVERWORLD_WEATHER_NONE
	ret

GetWeatherTint:
; No palette tint while "Weather" is Off.
	ld a, [wOptions2]
	bit OW_WEATHER_OFF_F, a
	jr nz, .none
	ld a, [wFieldWeather]
	cp WEATHER_HAIL + 1
	jr nc, .none
	push hl
	push de
	ld e, a
	ld d, 0
	ld hl, .FieldWeatherTints
	add hl, de
	ld a, [hl]
	pop de
	pop hl
	and a
	ret
.none
	xor a
	ret

.FieldWeatherTints:
; entries correspond to WEATHER_* constants
	db WEATHER_TINT_NONE      ; WEATHER_NONE
	db WEATHER_TINT_RAIN      ; WEATHER_RAIN
	db WEATHER_TINT_SUN       ; WEATHER_SUN
	db WEATHER_TINT_SANDSTORM ; WEATHER_SANDSTORM
	db WEATHER_TINT_SNOW      ; WEATHER_HAIL

; Map setup

LoadObjectsWeather::
; After the map's objects and callbacks (which can change the weather).
	call SetCurrentWeather
	call SelectWeatherObjPalette
	jp LoadWeatherGraphics

SetCurrentWeather::
	ld a, [wPreviousFieldWeather]
	ld b, a
	ld a, [wFieldWeather]
	cp b
	ret z ; same weather continues across the map change

	ld a, b
	call TranslateFieldWeatherToOverworld
	jr z, .start_now
	ld a, OVERWORLD_WEATHER_COOLDOWN
	ld [wOverworldWeatherCooldown], a
	ret

.start_now
	ld a, [wFieldWeather]
	ld [wPreviousFieldWeather], a
	xor a
	ld [wOverworldWeatherCooldown], a
	call LoadWeatherGraphics
	jp EnsureWeatherObjectPalette

ClearWeather::
	call CancelWeatherFade
	call GetActiveOverworldWeather
	call nz, ClearWeatherSprites
	xor a
	ld [wWeatherFlags], a
	ld [wOverworldWeatherTimer], a
	ld [wOverworldWeatherCooldown], a
	ld [wWeatherFadeSteps], a
	ld [wWeatherFadeFrame], a
	ld [wPreviousFieldWeather], a
	ld [wPalTintWeather], a
	ld [wPrevPalTintWeather], a
	ld a, WEATHER_PAL_SLOT_NONE
	ld [wWeatherPalSlot], a
	ret

SetWeatherPaletteSlot:
; a = OBJ palette, or WEATHER_PAL_SLOT_NONE
	push bc
	cp NUM_OBJ_PALS
	jr c, .valid
	ld a, WEATHER_PAL_SLOT_NONE
.valid
	ld b, a
	ld a, [wWeatherPalSlot]
	cp b
	jr z, .done
	call ClearWeatherSprites
	ld a, b
	ld [wWeatherPalSlot], a
.done
	pop bc
	ret

SelectWeatherObjPalette::
; Pick an OBJ palette for the weather particles that no object is using.
; CheckForUsedObjPals reserves it afterwards, so the dynamic allocator
; never hands it to an object.
	push bc
	push de
	push hl
	call GetActiveOverworldWeather
	jr nz, .active
	ld a, WEATHER_PAL_SLOT_NONE
	jr .select

.active
	; Keep the current slot across connections when possible.
	ld a, [wWeatherPalSlot]
	cp NUM_OBJ_PALS
	jr c, .select

	; Otherwise take the preferred slot, or the first one no object is using.
	ld a, [wUsedObjectPals]
	cpl ; free slots now have set bits
	and a
	ld a, WEATHER_PAL_SLOT_NONE ; every slot is in use: no particles for now
	jr z, .select
	ld a, [wUsedObjectPals]
	cpl
	ld c, a
	ld a, PREFERRED_WEATHER_PAL_SLOT
	bit PREFERRED_WEATHER_PAL_SLOT, c
	jr nz, .select
	ld a, c
	ld b, -1
.find_free_slot
	inc b
	rrca
	jr nc, .find_free_slot
	ld a, b

.select
	call SetWeatherPaletteSlot
	pop hl
	pop de
	pop bc
	ret

ClearReservedWeatherSprites:
; Clear weather from the OAM reserved by another field effect.
	ld a, [wVramState]
	bit 1, a
	ret z
	ld hl, wVirtualOAM + (NUM_SPRITE_OAM_STRUCTS - RESERVED_OAM_STRUCTS) * SPRITEOAMSTRUCT_LENGTH
	ld b, RESERVED_OAM_STRUCTS
	jr ClearWeatherSpritesFrom

ClearWeatherSprites::
	push hl
	push bc
	ld hl, wVirtualOAM
	ld b, NUM_SPRITE_OAM_STRUCTS
	call ClearWeatherSpritesFrom
	pop bc
	pop hl
	ret

ClearWeatherSpritesFrom:
; Clear the weather particles among b OAM entries at hl.
.loop
	call IsWeatherSprite
	jr nz, .next
	xor a
	ld [hli], a
	ld [hli], a
	ld [hli], a
	ld [hld], a
	dec l
	dec l
.next
	ld a, l
	add SPRITEOAMSTRUCT_LENGTH
	ld l, a
	dec b
	jr nz, .loop
	ret

PauseWeather::
	ld hl, wWeatherFlags
	set WEATHER_PAUSED_F, [hl]
	call ClearWeatherSprites
	jp CancelWeatherFade

ResumeWeatherAfterText::
	ld hl, wWeatherFlags
	res WEATHER_PAUSED_F, [hl]
	; fallthrough

PrepareWeatherForFullScreen::
	call ClearWeatherSprites
	jp CancelWeatherFade

ResumeWeather::
	ld hl, wWeatherFlags
	res WEATHER_PAUSED_F, [hl]
	ret

LoadWeatherGraphics::
; Load the active particle tiles into VRAM bank 0.
	call GetActiveOverworldWeather
	ret z
	ld c, a
	ld b, 0
	ld hl, WeatherGraphics - 3
	add hl, bc
	add hl, bc
	add hl, bc
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld c, [hl]
	ld b, BANK(WeatherRainGFX)
	ld hl, vTiles0 tile OVERWORLD_WEATHER_TILE
	ldh a, [rVBK]
	push af
	xor a
	ldh [rVBK], a
	call Get2bpp
	pop af
	ldh [rVBK], a
	ret

weather_gfx: MACRO
	dw \1
	db \2
ENDM

WeatherGraphics:
; entries correspond to OVERWORLD_WEATHER_* constants, after NONE
	weather_gfx WeatherRainGFX, 2
	weather_gfx WeatherSnowGFX, 1
	weather_gfx WeatherSandGFX, 1
	weather_gfx WeatherBlossomGFX, 1

GetWeatherObjectPalettePointer:
; a: OVERWORLD_WEATHER_*; return hl
	dec a
	add a
	add a ; four times of day per weather
	ld b, a
	ld a, [wTimeOfDayPal]
	maskbits NUM_DAYTIMES
	add b
	add a
	add a
	add a ; one palette
	ld c, a
	ld b, 0
	ld hl, WeatherObjectPalettes
	add hl, bc
	ret

LoadWeatherObjectPalette::
; Load the particle palette into its OBJ palette of wOBPals1.
	push af
	push bc
	push de
	push hl
	call GetActiveOverworldWeather
	jr z, .done
	ld c, a
	ld a, [wWeatherPalSlot]
	cp NUM_OBJ_PALS
	jr nc, .done
	push af
	ld a, c
	call GetWeatherObjectPalettePointer
	pop af
	add a
	add a
	add a
	add LOW(wOBPals1)
	ld e, a
	adc HIGH(wOBPals1)
	sub e
	ld d, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOBPals1)
	ldh [rSVBK], a
	ld bc, 1 palettes
	call CopyBytes
	pop af
	ldh [rSVBK], a
.done
	pop hl
	pop de
	pop bc
	pop af
	ret

EnsureWeatherObjectPalette:
; Restore the particle palette after an object palette reload.
	call LoadWeatherObjectPalette
	call GetActiveOverworldWeather
	ret z
	ld a, [wWeatherFlags]
	bit WEATHER_FADE_ACTIVE_F, a
	ret nz
	ld a, [wWeatherPalSlot]
	cp NUM_OBJ_PALS
	ret nc
	add a
	add a
	add a
	ld c, a
	ld b, 0
	ld hl, wOBPals1
	add hl, bc
	ld de, wOBPals2
	ld a, e
	add c
	ld e, a
	jr nc, .bank
	inc d
.bank
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOBPals1)
	ldh [rSVBK], a
	push hl
	push de
	ld b, PALETTE_SIZE
.compare_loop
	ld a, [de]
	cp [hl]
	jr nz, .copy
	inc de
	inc hl
	dec b
	jr nz, .compare_loop
	pop de
	pop hl
	jr .restore_bank
.copy
	pop de
	pop hl
	ld bc, 1 palettes
	call CopyBytes
	ld a, TRUE
	ldh [hCGBPalUpdate], a
.restore_bank
	pop af
	ldh [rSVBK], a
	ret

WeatherObjectPalettes:
; rain
	RGB 28, 31, 16, 21, 21, 31, 16, 22, 31, 00, 00, 00 ; morn
	RGB 27, 31, 27, 21, 21, 31, 16, 22, 31, 00, 00, 00 ; day
	RGB 15, 14, 24, 16, 14, 19, 16, 16, 31, 00, 00, 00 ; nite
	RGB 31, 21, 14, 16, 14, 19, 16, 16, 31, 00, 00, 00 ; eve
; snow
	RGB 28, 31, 16, 31, 31, 31, 31, 31, 31, 00, 00, 00 ; morn
	RGB 27, 31, 27, 31, 31, 31, 31, 31, 31, 00, 00, 00 ; day
	RGB 15, 14, 24, 24, 24, 31, 24, 24, 31, 00, 00, 00 ; nite
	RGB 31, 21, 14, 31, 31, 31, 31, 31, 31, 00, 00, 00 ; eve
; sandstorm
	RGB 28, 31, 16, 22, 19, 09, 11, 05, 00, 15, 09, 02 ; morn
	RGB 27, 31, 27, 22, 19, 09, 11, 05, 00, 15, 09, 02 ; day
	RGB 15, 14, 24, 16, 14, 10, 08, 04, 05, 10, 09, 09 ; nite
	RGB 31, 21, 14, 22, 19, 09, 11, 05, 00, 15, 09, 02 ; eve
; cherry blossoms (pink, like the pink NPC palette)
	RGB 28, 31, 16, 31, 22, 10, 31, 10, 11, 00, 00, 00 ; morn
	RGB 27, 31, 27, 31, 19, 10, 31, 10, 11, 00, 00, 00 ; day
	RGB 15, 14, 24, 16, 09, 09, 17, 07, 08, 00, 00, 00 ; nite
	RGB 31, 21, 14, 31, 19, 10, 31, 10, 11, 00, 00, 00 ; eve
WeatherObjectPalettesEnd:
	assert WeatherObjectPalettesEnd - WeatherObjectPalettes == (NUM_OVERWORLD_WEATHER_TYPES - 1) * NUM_DAYTIMES * PALETTE_SIZE

; OAM helpers

IsWeatherSprite:
; hl = OAM entry; return z for a visible weather particle
	ld a, [hl]
	and a
	jr z, .no
	cp WEATHER_OAM_HIDDEN_Y
	jr nc, .no
	push bc
	inc l
	inc l
	ld a, [hli]
	sub OVERWORLD_WEATHER_TILE
	cp NUM_OVERWORLD_WEATHER_TILES
	ld a, [wWeatherPalSlot]
	ld c, [hl]
	dec l
	dec l
	dec l
	jr nc, .no_pop
	cp c
	pop bc
	ret
.no_pop
	pop bc
.no
	or 1 ; nz
	ret

ScanForEmptyOAM:
; Search backwards for free OAM in the weather's part of it. Return its
; entry in hl, or carry if none is free.
	ldh a, [hUsedSpriteIndex]
	ld c, a
	ld a, [wVramState]
	bit 1, a
	ld l, WEATHER_OAM_SIZE - SPRITEOAMSTRUCT_LENGTH
	ld b, (NUM_SPRITE_OAM_STRUCTS - MAX_OVERWORLD_WEATHER_PARTICLES) * SPRITEOAMSTRUCT_LENGTH
	jr z, .got_end
	ld l, (NUM_SPRITE_OAM_STRUCTS - RESERVED_OAM_STRUCTS - 1) * SPRITEOAMSTRUCT_LENGTH
	ld b, (NUM_SPRITE_OAM_STRUCTS - RESERVED_OAM_STRUCTS - MAX_OVERWORLD_WEATHER_PARTICLES) * SPRITEOAMSTRUCT_LENGTH
.got_end
	ld a, c
	cp b
	jr nc, .got_start
	ld c, b
.got_start
	ld h, HIGH(wVirtualOAM)
.loop
	ld a, l
	cp c
	jr c, .none
	ld a, [hl]
	and a
	ret z
	cp WEATHER_OAM_HIDDEN_Y
	jr c, .used
	and a
	ret
.used
	ld a, l
	sub SPRITEOAMSTRUCT_LENGTH
	ld l, a
	jr nc, .loop
.none
	scf
	ret

SetWeatherParticle:
; hl = tile byte, a = tile ID
	ld [hli], a
	ld a, [wWeatherPalSlot]
	ld [hl], a
	ret

SpawnFromTopOrRight:
; hl = free OAM entry, z = enter from the right edge. Leave hl at its tile.
	jr z, .from_right
	ld [hl], 1 ; y (just above the screen)
	inc l
	ld a, SCREEN_WIDTH_PX + 7
	call WeatherRandomRange
	add TILE_WIDTH
	ld [hli], a
	ret
.from_right
	ld a, WEATHER_OAM_HIDDEN_Y - 1
	call WeatherRandomRange
	inc a
	ld [hli], a
	ld [hl], SCREEN_WIDTH_PX + TILE_WIDTH
	inc l
	ret

GetPlayerStepY:
; Ignore camera movement from screen shake.
	ld a, [wWeatherFlags]
	bit WEATHER_IGNORE_PLAYER_Y_F, a
	ld a, 0
	ret nz
	ld a, [wPlayerStepVectorY]
	ret

IsEvenSpriteIndex:
	ld a, e
	rra
	rra
	and 1
	ret

Despawn:
; de = OAM entry
	ld h, d
	ld l, e
	xor a
	ld [hli], a
	ld [hli], a
	ld [hli], a
	ld [hl], a
	ret

ForEachWeatherSprite:
; Call hl for each particle. de points to its OAM entry.
	ld de, wVirtualOAM + (NUM_SPRITE_OAM_STRUCTS - MAX_OVERWORLD_WEATHER_PARTICLES) * SPRITEOAMSTRUCT_LENGTH
	ld b, MAX_OVERWORLD_WEATHER_PARTICLES
	ld a, [wVramState]
	bit 1, a
	jr z, .loop
	ld de, wVirtualOAM + (NUM_SPRITE_OAM_STRUCTS - RESERVED_OAM_STRUCTS - MAX_OVERWORLD_WEATHER_PARTICLES) * SPRITEOAMSTRUCT_LENGTH
.loop
	; skip empty and hidden slots without the full check
	ld a, [de]
	and a
	jr z, .next
	cp WEATHER_OAM_HIDDEN_Y
	jr nc, .next
	push hl
	push bc
	ld h, d
	ld l, e
	call IsWeatherSprite
	pop bc
	pop hl
	jr nz, .next
	push hl
	push bc
	push de
	call _hl_
	pop de
	pop bc
	pop hl
.next
	ld a, e
	add SPRITEOAMSTRUCT_LENGTH
	ld e, a
	dec b
	jr nz, .loop
	ret

; Rain

DoOverworldRain:
	call TryRainLightning
rept 3
	call ScanForEmptyOAM
	jr c, DoRainFall
	call SpawnRainDrop
endr
	; fallthrough

DoRainFall:
	ld hl, .Update
	call ForEachWeatherSprite

	; Splashes last four weather ticks.
	ld a, [wOverworldWeatherTimer]
	and %1110
	ret nz
	ld hl, .HideSplash
	jr ForEachWeatherSprite

.HideSplash:
	ld hl, SPRITEOAMSTRUCT_TILE_ID
	add hl, de
	ld a, [hl]
	cp RAINSPLASH_TILE
	ret nz
	jr Despawn

.Update:
	ld hl, SPRITEOAMSTRUCT_TILE_ID
	add hl, de
	ld a, [hl]
	cp RAINSPLASH_TILE
	jr z, .update_splash

	; 5% chance to splash.
	call WeatherRandom
	cp 5 percent
	jr nc, .fall
	ld [hl], RAINSPLASH_TILE
	ret

.fall
	; Offset movement so particles stay in place relative to the map.
	call GetPlayerStepY
	add a
	add a
	ld c, a
	ld a, [de]
	sub c
	ld c, a
	call IsEvenSpriteIndex
	add a
	add c
	add 8 ; minimum fall speed
	cp WEATHER_OAM_HIDDEN_Y
	jp nc, Despawn
	ld [de], a

	ld a, [wPlayerStepVectorX]
	add a
	add a
	ld c, a
	ld h, d
	ld l, e
	inc l
	ld a, [hl]
	sub c
	ld c, a
	call IsEvenSpriteIndex
	add a
	ld b, a
	ld a, c
	sub b
	jp c, Despawn
	sub 4 ; minimum leftward drift
	jp c, Despawn
	ld [hl], a
	ret

.update_splash
	; Splashes only follow the camera.
	call GetPlayerStepY
	add a
	ld c, a
	ld a, [de]
	sub c
	cp WEATHER_OAM_HIDDEN_Y
	jp nc, Despawn
	ld [de], a
	ld a, [wPlayerStepVectorX]
	add a
	ld c, a
	ld h, d
	ld l, e
	inc l
	ld a, [hl]
	sub c
	ld [hl], a
	ret

SpawnRainDrop:
; hl = free OAM entry; enter from the top or right edge
	call WeatherRandom
	and 1
	call SpawnFromTopOrRight
	ld a, RAINDROP_TILE
	jp SetWeatherParticle

; Snow

DoOverworldSnow:
rept 2
	call ScanForEmptyOAM
	jr c, DoSnowFall
	call SpawnSnowFlake
endr
	; fallthrough

DoSnowFall:
	ld hl, .Update
	jp ForEachWeatherSprite

.Update:
	; Occasionally melt.
	call WeatherRandom
	cp 1 percent
	jr nc, DriftWeatherParticle
	call WeatherRandom
	cp 10 percent
	jp c, Despawn
	; fallthrough

DriftWeatherParticle:
; Fall (faster for every other particle) and wiggle left; despawn at an edge.
	call GetPlayerStepY
	add a
	ld c, a
	ld a, [de]
	sub c
	ld c, a
	call IsEvenSpriteIndex
	add c
	add 2 ; minimum fall speed
	cp WEATHER_OAM_HIDDEN_Y
	jp nc, Despawn
	ld [de], a

	; Wiggle left half the time.
	ld a, [wPlayerStepVectorX]
	add a
	ld c, a
	call WeatherRandom
	and 1
	jr nz, .no_wiggle
	inc c
.no_wiggle
	ld h, d
	ld l, e
	inc l
	ld a, [hl]
	sub c ; c is negative while walking left, so ignore the carry
	jp z, Despawn ; reached the left edge
	cp SCREEN_WIDTH_PX + 2 * TILE_WIDTH
	jp nc, Despawn ; off the right edge, or wrapped past the left edge
	ld [hl], a
	ret

SpawnSnowFlake:
; hl = free OAM entry
	; 40% chance to spawn.
	call WeatherRandom
	cp 40 percent
	ret nc
	; Enter from the right one-quarter of the time.
	call WeatherRandom
	and %11
	call SpawnFromTopOrRight
	ld a, SNOWFLAKE_TILE
	jp SetWeatherParticle

; Cherry blossoms: petals come in from the top and right screen edges,
; and drift down like snow.

DoOverworldCherryBlossoms:
	call ScanForEmptyOAM
	jr c, DoCherryBlossomFall
	call SpawnCherryBlossom
	; fallthrough

DoCherryBlossomFall:
	ld hl, .Update
	jp ForEachWeatherSprite

.Update:
	; Each petal has a 1% chance per tick of despawning.
	call WeatherRandom
	cp 1 percent
	jp c, Despawn
	jr DriftWeatherParticle

SpawnCherryBlossom:
; hl = free OAM entry
	; 20% chance to spawn.
	call WeatherRandom
	cp 20 percent
	ret nc
	; Enter from the right one-quarter of the time, otherwise the top.
	call WeatherRandom
	and %11
	call SpawnFromTopOrRight
	ld a, CHERRYLEAF_TILE
	jp SetWeatherParticle

; Sandstorm

DoOverworldSandstorm:
rept 3
	call ScanForEmptyOAM
	jr c, DoSandFall
	call SpawnSandDrop
endr
	; fallthrough

DoSandFall:
	ld hl, .Update
	jp ForEachWeatherSprite

.Update:
	; 5% chance to vanish.
	call WeatherRandom
	cp 5 percent
	jp c, Despawn

	; Blow up and left.
	call GetPlayerStepY
	add a
	add a
	ld c, a
	ld a, [de]
	sub c
	ld c, a
	call IsEvenSpriteIndex
	add a
	add c
	sub 4 ; minimum rise speed
	jp c, Despawn
	cp WEATHER_OAM_HIDDEN_Y
	jp nc, Despawn
	and a
	jp z, Despawn
	ld [de], a

	ld a, [wPlayerStepVectorX]
	add a
	add a
	ld c, a
	ld h, d
	ld l, e
	inc l
	ld a, [hl]
	sub c
	ld c, a
	call IsEvenSpriteIndex
	add a
	ld b, a
	ld a, c
	sub b
	jp c, Despawn
	sub 12 ; minimum leftward speed
	jp c, Despawn
	ld [hl], a
	ret

SpawnSandDrop:
; hl = free OAM entry; enter from the bottom or right edge
	call WeatherRandom
	and 1
	jr z, .from_right
	ld [hl], SCREEN_HEIGHT_PX + TILE_WIDTH
	inc l
	ld a, SCREEN_WIDTH_PX + 7
	call WeatherRandomRange
	add TILE_WIDTH
	ld [hli], a
	jr .finish
.from_right
	call SpawnFromTopOrRight ; z
.finish
	ld a, SANDSTORM_TILE
	jp SetWeatherParticle

; Weather tint
; Each channel becomes min(31, (channel * multiplier + 8) / 16 + add).

ApplyMapWeatherPalettes::
; Tint the map's BG palettes, but not the text palette. Object palettes
; are tinted as they are loaded (see LoadObjPal).
	push af
	push bc
	push de
	push hl
	ld hl, wBGPals1
	ld c, PAL_BG_TEXT
	call ApplyWeatherTint
	pop hl
	pop de
	pop bc
	pop af
	ret

ApplyWeatherTint_DE::
; de = first palette, c = number of palettes (for farcall)
	ld h, d
	ld l, e
	; fallthrough

ApplyWeatherTint:
; hl = first palette, c = number of palettes
; Tints each color through precomputed per-channel tables (WeatherTintTables):
; this runs for every color of the map palettes whenever they are rebuilt
; (e.g. crossing into a connected map), so it has to be quick.
	push af
	push bc
	push de
	push hl
	ldh a, [rSVBK]
	push af

	ld a, BANK(wFieldWeather)
	ldh [rSVBK], a
	call GetWeatherTint
	jr z, .done
	; Table rows are 128 bytes (96 used) in a 256-aligned table, so a row's
	; address is d = HIGH(WeatherTintTables) + row / 2, e = (row & 1) * $80,
	; and any entry in the row is just h = d, l = e | offset (no carry).
	dec a
	add a
	add a ; * NUM_DAYTIMES
	ld b, a
	ld a, [wTimeOfDayPal]
	maskbits NUM_DAYTIMES
	add b ; row
	srl a
	ld e, 0
	rr e ; (row & 1) * $80
	add HIGH(WeatherTintTables)
	ld d, a

	ld a, BANK(wBGPals1)
	ldh [rSVBK], a
	ld a, c
	add a
	add a ; 4 colors per palette
	ldh [hProduct + 2], a
.color_loop
	ld a, [hli]
	ld b, a ; b = low byte: gggrrrrr
	ld a, [hld]
	ld c, a ; c = high byte: 0bbbbbgg
	push hl
	ld h, d

	; red
	ld a, b
	and %11111
	or e
	ld l, a
	ld a, [hl]
	ldh [hProduct], a

	; green
	ld a, c
	and %11
	add a
	add a
	add a
	ld l, a
	ld a, b
	swap a
	rrca
	and %111
	or l
	add 32
	or e
	ld l, a
	ld a, [hl]
	ldh [hProduct + 1], a

	; blue
	ld a, c
	rrca
	rrca
	and %11111
	add 64
	or e
	ld l, a
	ld a, [hl]

	; high byte: 0bbbbbgg
	add a
	add a
	ld c, a
	ldh a, [hProduct + 1]
	ld b, a
	rrca
	rrca
	rrca
	and %11
	or c
	ld c, a
	; low byte: gggrrrrr
	ld a, b
	and %111
	swap a
	add a
	ld b, a
	ldh a, [hProduct]
	or b

	pop hl
	ld [hli], a
	ld a, c
	ld [hli], a
	ldh a, [hProduct + 2]
	dec a
	ldh [hProduct + 2], a
	jr nz, .color_loop

.done
	pop af
	ldh [rSVBK], a
	pop hl
	pop de
	pop bc
	pop af
	ret

; Rain lightning

TryRainLightning:
; Occasional checks during any rain: 25%, about once every 4.3 seconds.
	ld a, [wOverworldWeatherTimer]
	cp RAIN_LIGHTNING_CHECK_FRAME
	ret nz
	ld a, [wFieldWeather]
	cp WEATHER_RAIN
	ret nz
	ldh a, [hCGB]
	and a
	ret z
	ld a, [wWeatherFlags]
	and (1 << WEATHER_PAUSED_F) | (1 << WEATHER_FADE_ACTIVE_F) | (1 << WEATHER_IGNORE_PLAYER_Y_F)
	ret nz
	ld a, [wOverworldWeatherCooldown]
	and a
	ret nz
	ld a, [wScriptRunning]
	and a
	ret nz
	call WeatherRandom
	cp RAIN_LIGHTNING_CHANCE
	ret nc
	; fallthrough

RainLightning:
; A white flash and thunder, using the weather fade. The map's palettes stay
; in wBGPals1/wOBPals1 and only the displayed palettes are whitened, so no
; map or sprite palette reload is needed.
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBGPals2)
	ldh [rSVBK], a
	ld a, $ff
	ld hl, wBGPals2
	ld bc, WEATHER_FADE_BUFFER_SIZE
	call ByteFill
	ld a, $ff
	ld hl, wWeatherFadeStartPalettes
	ld bc, WEATHER_FADE_BUFFER_SIZE
	call ByteFill
	pop af
	ldh [rSVBK], a
	ld a, WEATHER_FADE_STEPS
	ld [wWeatherFadeSteps], a
	xor a
	ld [wWeatherFadeFrame], a
	ld hl, wWeatherFlags
	set WEATHER_FADE_ACTIVE_F, [hl]
	set WEATHER_LIGHTNING_FADE_F, [hl]
	set WEATHER_LIGHTNING_HOLD_F, [hl]
	ld a, TRUE
	ldh [hCGBPalUpdate], a
	ld de, SFX_THUNDER
	jp PlaySFX

CancelRainLightning:
; Opening a menu or textbox, or changing maps, must never leave a white screen.
	ld hl, wWeatherFlags
	bit WEATHER_LIGHTNING_FADE_F, [hl]
	ret z
	push bc
	push de
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBGPals1)
	ldh [rSVBK], a
	ld hl, wBGPals1
	ld de, wBGPals2
	ld bc, WEATHER_FADE_BUFFER_SIZE
	call CopyBytes
	pop af
	ldh [rSVBK], a
	ld a, TRUE
	ldh [hCGBPalUpdate], a
	pop de
	pop bc
	ret

; Map connection fade

SaveWeatherFadeSource::
; Save the displayed palettes before loading the connected map.
	push af
	push bc
	push de
	push hl
	call CancelWeatherFade
	call GetWeatherTint
	ld [wPrevPalTintWeather], a
	ld [wPalTintWeather], a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBGPals2)
	ldh [rSVBK], a
	ld hl, wBGPals2
	ld de, wWeatherFadeStartPalettes
	ld bc, WEATHER_FADE_BUFFER_SIZE
	call CopyBytes
	pop af
	ldh [rSVBK], a
	pop hl
	pop de
	pop bc
	pop af
	ret

MapConnWeatherFade::
; Fade the BG palettes into the new map's when the weather tint changes,
; otherwise show the new map's palettes at once (RetainOldPalettes).
	call GetWeatherTint
	ld [wPalTintWeather], a
	ld b, a
	ld a, [wPrevPalTintWeather]
	cp b
	jr nz, .fade
	call CancelWeatherFade
	farcall _UpdateTimePals
	ret

.fade
	ld a, WEATHER_FADE_STEPS
	ld [wWeatherFadeSteps], a
	xor a
	ld [wWeatherFadeFrame], a
	ld hl, wWeatherFlags
	res WEATHER_LIGHTNING_FADE_F, [hl]
	res WEATHER_LIGHTNING_HOLD_F, [hl]
	set WEATHER_FADE_ACTIVE_F, [hl]
	; Show the connected map's OBJ palettes at once, so its sprites don't
	; fade in. Only the BG palettes are faded: WeatherFadeStep skips the
	; OBJ quarters.
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOBPals2)
	ldh [rSVBK], a
	ld hl, wOBPals1
	ld de, wOBPals2
	ld bc, 8 palettes
	call CopyBytes
	pop af
	ldh [rSVBK], a
	ld a, TRUE
	ldh [hCGBPalUpdate], a
	ret

CancelWeatherFade::
	call CancelRainLightning
	xor a
	ld [wWeatherFadeSteps], a
	ld [wWeatherFadeFrame], a
	ld hl, wWeatherFlags
	res WEATHER_FADE_ACTIVE_F, [hl]
	res WEATHER_LIGHTNING_FADE_F, [hl]
	res WEATHER_LIGHTNING_HOLD_F, [hl]
	ret

WeatherFadeStep:
; Update four palettes per frame.
	ld a, [wWeatherFlags]
	bit WEATHER_PAUSED_F, a
	ret nz
	bit WEATHER_FADE_ACTIVE_F, a
	ret z
	bit WEATHER_LIGHTNING_HOLD_F, a
	jr z, .fade
	ld hl, wWeatherFlags
	res WEATHER_LIGHTNING_HOLD_F, [hl]
	ret

.fade
	ld a, [wWeatherFadeSteps]
	and a
	jp z, .cancel
	ld b, a ; steps left (WEATHER_FADE_STEPS .. 1)

	ld a, [wWeatherFadeFrame]
	ld c, a
	inc a
	and %11
	ld [wWeatherFadeFrame], a
	; The fade covers wBGPals2's eight BG palettes in two 32-byte quarters
	; (c = 0, 1). The OBJ quarters (c = 2, 3) are only faded by lightning:
	; map connections show the OBJ palettes at once.
	ld a, c
	swap a
	add a ; * 4 palettes (32 bytes)
	add LOW(wBGPals2)
	ld l, a
	adc HIGH(wBGPals2)
	sub l
	ld h, a
	ld a, c
	cp %11 ; last quarter of the step?
	push af
	ld a, [wWeatherFlags]
	and 1 << WEATHER_LIGHTNING_FADE_F
	ld d, a ; keep the flag across the WRAM bank switch
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBGPals2)
	ldh [rSVBK], a

	ld a, c
	cp 2 ; OBJ quarters
	jr c, .fade_quarter
	ld a, d
	and a
	jp z, .stepped
.fade_quarter

	ld a, b
	dec a
	jp z, .last_step
	push hl
	ld a, WEATHER_FADE_STEPS
	sub b
	ld c, a
	ld b, 0
	ld hl, WeatherFadeProgress
	add hl, bc
	ld a, [hl]
	ldh [hWeatherFadeProgress], a
	pop hl

	ld c, 4 * NUM_PAL_COLORS
.color_loop
	push bc
	push hl
	ld bc, wWeatherFadeStartPalettes - wBGPals2
	add hl, bc
	ld a, [hli]
	ld e, a ; start low:  gggrrrrr
	ld d, [hl] ; start high: 0bbbbbgg
	pop hl
	push hl
	ld bc, wBGPals1 - wBGPals2
	add hl, bc
	ld a, [hli]
	ld c, a ; target low
	ld b, [hl] ; target high
	cp e
	jr nz, .lerp
	ld a, b
	cp d
	jr z, .store
.lerp

	; red
	ld a, c
	and %11111
	ld l, a
	ld a, e
	and %11111
	call LerpChannel
	push af

	; green
	ld a, b
	and %11
	add a
	add a
	add a
	ld l, a
	ld a, c
	swap a
	rrca
	and %111
	or l
	ld l, a
	ld a, d
	and %11
	add a
	add a
	add a
	ld h, a
	ld a, e
	swap a
	rrca
	and %111
	or h
	call LerpChannel
	push af

	; blue
	ld a, b
	rrca
	rrca
	and %11111
	ld l, a
	ld a, d
	rrca
	rrca
	and %11111
	call LerpChannel

	; repack
	add a
	add a
	ld d, a
	pop af ; green
	ld e, a
	rrca
	rrca
	rrca
	and %11
	or d
	ld d, a
	ld a, e
	and %111
	swap a
	add a
	ld e, a
	pop af ; red
	or e
	ld e, a
.store
	pop hl
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	pop bc
	dec c
	jr nz, .color_loop
	jr .stepped

.last_step
	; Copy the target exactly on the final step.
	ld d, h
	ld e, l
	ld bc, wBGPals1 - wBGPals2
	add hl, bc
	ld bc, 4 palettes
	call CopyBytes
.stepped
	pop af
	ldh [rSVBK], a
	ld a, TRUE
	ldh [hCGBPalUpdate], a
	pop af
	ret nz ; the rest of this step happens in the next frames
	ld hl, wWeatherFadeSteps
	dec [hl]
	ret nz
	; fallthrough

.cancel
	ld hl, wWeatherFlags
	res WEATHER_FADE_ACTIVE_F, [hl]
	res WEATHER_LIGHTNING_FADE_F, [hl]
	res WEATHER_LIGHTNING_HOLD_F, [hl]
	ret

WeatherFadeProgress:
k = 1
rept WEATHER_FADE_STEPS - 1
	db k * 256 / WEATHER_FADE_STEPS
k = k + 1
endr
WeatherFadeProgressEnd:
	assert WeatherFadeProgressEnd - WeatherFadeProgress == WEATHER_FADE_STEPS - 1

LerpChannel:
; a = start channel, l = target channel
	cp l
	ret z
	ld h, a
	jr c, .up
	sub l
	call .Scale
	ld l, a
	ld a, h
	sub l
	ret
.up
	ld a, l
	sub h
	call .Scale
	add h
	ret

.Scale:
; a = (a * progress + 128) / 256
	push hl
	push de
	push bc
	ld c, a
	ldh a, [hWeatherFadeProgress]
	ld e, a
	ld d, 0
	ld hl, 128
.bits
	srl c
	jr nc, .no_add
	add hl, de
.no_add
	sla e
	rl d
	ld a, c
	and a
	jr nz, .bits
	ld a, h
	pop bc
	pop de
	pop hl
	ret

WeatherRandom:
; Cheap 16-bit xorshift (7, 9, 8) for weather particles, instead of Random,
; which up to 16 particles call several times per weather tick.
; Return a. Preserve bc, de and hl.
	push hl
	ldh a, [hWeatherRandom]
	ld l, a
	ldh a, [hWeatherRandom + 1]
	ld h, a
	or l
	jr nz, .seeded
	ldh a, [rDIV]
	or 1
	ld l, a
.seeded
	ld a, h
	rra
	ld a, l
	rra
	xor h
	ld h, a
	ld a, l
	rra
	ld a, h
	rra
	xor l
	ld l, a
	xor h
	ld h, a
	ldh [hWeatherRandom + 1], a
	ld a, l
	ldh [hWeatherRandom], a
	xor h
	pop hl
	ret

WeatherRandomRange:
; Return a random number from 0 to a - 1 (a > 0). Preserve bc, de and hl.
	push bc
	ld c, a
	call WeatherRandom
.mod
	cp c
	jr c, .done
	sub c
	jr .mod
.done
	pop bc
	ret

; Battles

StartMapWeatherBattle::
; A battle that starts in map weather (and no weather from an ability)
; starts with that weather for MAP_WEATHER_BATTLE_TURNS turns.
	ld a, [wLinkMode]
	and a
	ret nz
	ld a, [wBattleWeather]
	and a ; WEATHER_NONE
	ret nz
	ld a, [wFieldWeather]
	and a
	ret z
	cp WEATHER_HAIL + 1
	ret nc ; map-only weather (cherry blossoms)
	ld [wBattleWeather], a
	ld a, MAP_WEATHER_BATTLE_TURNS
	ld [wWeatherCount], a
	farcall CalcBothBattleStats
	ld a, [wBattleWeather]
	dec a
	ld c, a
	ld b, 0
	ld hl, .Weathers
	add hl, bc
	add hl, bc
	add hl, bc
	add hl, bc
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push hl
	farcall FarPlayBattleAnimation
	pop hl
	jp StdBattleTextbox

.Weathers:
; entries correspond to WEATHER_* constants, after WEATHER_NONE
	dw ANIM_IN_RAIN,      DownpourText
	dw ANIM_IN_SUN,       SunGotBrightText
	dw ANIM_IN_SANDSTORM, SandstormBrewedText
	dw ANIM_IN_HAIL,      HailStartsText

SECTION "Overworld Weather GFX", ROMX

WeatherRainGFX:   INCBIN "gfx/overworld/weather/rain_splash.2bpp"
WeatherSnowGFX:   INCBIN "gfx/overworld/weather/snow.2bpp"
; The source PNG contains a second unused tile; the renderer uses the first.
WeatherSandGFX:   INCBIN "gfx/overworld/weather/sand.2bpp", 0, 1 tiles
WeatherBlossomGFX: INCBIN "gfx/overworld/weather/cherry_blossom.2bpp"

	assert BANK(WeatherRainGFX) == BANK(WeatherBlossomGFX)

; 256-byte aligned, so ApplyWeatherTint indexes the 128-byte rows without
; carries. It reads them from its own bank ($44 in pokecrystal.link), so
; this section must be in the same bank.
SECTION "Weather Tint Tables", ROMX, ALIGN[8]

; For each weather tint and time of day: three 32-byte tables (red, green,
; blue) holding min(31, (channel * multiplier + 8) / 16 + add).
tint_channel_table: MACRO ; multiplier, add
tint_mult = \1
tint_add = \2
tint_v = 0
rept 32
tinted = ((tint_v * tint_mult + 8) >> 4) + tint_add
if tinted > 31
tinted = 31
endc
	db tinted
tint_v = tint_v + 1
endr
ENDM

; red mult, red add, green mult, green add, blue mult, blue add
weather_tint: MACRO
	tint_channel_table \1, \2
	tint_channel_table \3, \4
	tint_channel_table \5, \6
	ds 32 ; pad each row to 128 bytes (see ApplyWeatherTint)
ENDM

WeatherTintTables:
; rain
	weather_tint  9, 2, 10, 1,  8, 4 ; morn
	weather_tint 10, 2, 10, 1,  9, 3 ; day
	weather_tint 10, 1, 10, 1,  9, 1 ; nite
	weather_tint  8, 2, 11, 0,  9, 3 ; eve
; snow
	weather_tint 12, 2, 12, 3, 12, 6 ; morn
	weather_tint 12, 2, 12, 3, 12, 6 ; day
	weather_tint 11, 1, 11, 1, 11, 3 ; nite
	weather_tint 12, 2, 12, 2, 12, 4 ; eve
; sandstorm
	weather_tint 11, 7, 10, 5,  8, 1 ; morn
	weather_tint 11, 7, 10, 5,  8, 1 ; day
	weather_tint 10, 3,  9, 2,  8, 0 ; nite
	weather_tint 11, 6, 10, 4,  8, 1 ; eve
; sun
	weather_tint 16, 2, 16, 2, 16, 1 ; morn
	weather_tint 16, 2, 16, 2, 16, 2 ; day
	weather_tint 16, 1, 16, 1, 16, 1 ; nite
	weather_tint 16, 2, 16, 1, 16, 0 ; eve
WeatherTintTablesEnd:
	assert WeatherTintTablesEnd - WeatherTintTables == (NUM_WEATHER_TINTS - 1) * NUM_DAYTIMES * 128
	assert BANK(WeatherTintTables) == BANK(ApplyWeatherTint), "WeatherTintTables must be in ApplyWeatherTint's bank"
