ResetBattleParameters::
	xor a
	ld [wBattleParticipantsNotFainted], a
	ld [wBattleParticipantsIncludingFainted], a
	ld [wBattlePlayerAction], a
	ld [wBattleEnded], a
	ld [wPlayerKnockOff], a
	ld [wEnemyKnockOff], a
	ld [wPlayerFlashFire], a
	ld [wEnemyFlashFire], a
	ld [wPlayerSpikes], a
	ld [wEnemySpikes], a
	ld [wPlayerStealthRocks], a
	ld [wEnemyStealthRocks], a
	ld [wPlayerToxicSpikes], a
	ld [wEnemyToxicSpikes], a
	ld [wPlayerSwitched], a
	ld [wEnemySwitched], a
	ld [wPlayerMonFainted], a
	ld [wEnemyMonFainted], a
	ld [wBothPokemonFainted], a
	ld [wBufferMonFormBuffer], a
;	ld [wMoveBounced], a
	ret

SwitchTurnCore2:
	ldh a, [hBattleTurn]
	xor 1
	ldh [hBattleTurn], a
	ret

Core2_NewTurnEndEffects:
	call HandleLeftovers
	call HandleMysteryberry
	call HandleDefrost
	call HandleSafeguard
	call HandleScreens
	call HandleRoost
	ld de, wBattleMonSpeed
	ld hl, wEnemyMonSpeed
	ld c, 2
	call CompareBytes
	jr z, .speed_tie
	jr nc, .player_goes_first
.enemy_goes_first
	call SetEnemyTurn
	farcall ResidualDamage
	ld a, [wBattleEnded]
	and a
	ret nz
	call SetPlayerTurn
	farcall ResidualDamage
	ret

.player_goes_first
	call SetPlayerTurn
	farcall ResidualDamage
	ld a, [wBattleEnded]
	and a
	ret nz
	call SetEnemyTurn
	farcall ResidualDamage
	jp SetPlayerTurn

.speed_tie
	call BattleRandom
	ld b, a
; Linked games share the same random numbers but see opposite sides
	ldh a, [hSerialConnectionStatus]
	cp USING_INTERNAL_CLOCK
	ld a, b
	jr nz, .got_random
	cpl
.got_random
	cp 50 percent + 1
	jr c, .player_goes_first
	jr .enemy_goes_first

HandleLeftovers:
	ldh a, [hSerialConnectionStatus]
	cp USING_EXTERNAL_CLOCK
	jr z, .DoEnemyFirst
	call SetPlayerTurn
	call .do_it
	call SetEnemyTurn
	jp .do_it

.DoEnemyFirst:
	call SetEnemyTurn
	call .do_it
	call SetPlayerTurn
.do_it

	; Aqua Ring heals 1/16 of max HP every turn if active
	ld a, BATTLE_VARS_SUBSTATUS5
	call GetBattleVar
	bit SUBSTATUS_AQUA_RING, a
	jr z, .aqua_ring_done
	ld hl, AQUA_RING
	call GetMoveIDFromIndex
	ld [wNamedObjectIndexBuffer], a
	call GetMoveName
	call .do_recovery
	; fallthrough
.aqua_ring_done
	callfar GetUserItem
	ld a, [hl]
	ld [wNamedObjectIndexBuffer], a
	call GetItemName
	ld a, b
	cp HELD_LEFTOVERS
	ret nz

.do_recovery
	ld hl, wBattleMonHP
	ldh a, [hBattleTurn]
	and a
	jr z, .got_hp
	ld hl, wEnemyMonHP

.got_hp
; Don't restore if we're already at max HP
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld c, a
	ld a, [hli]
	cp b
	jr nz, .restore
	ld a, [hl]
	cp c
	ret z

.restore
	farcall GetSixteenthMaxHP
	call SwitchTurnCore2
	farcall RestoreHP
	call SwitchTurnCore2
	ld hl, RecoveredWithSomethingText
	jp StdBattleTextbox

HandleMysteryberry:
	ldh a, [hSerialConnectionStatus]
	cp USING_EXTERNAL_CLOCK
	jr z, .DoEnemyFirst
	call SetPlayerTurn
	call .do_it
	call SetEnemyTurn
	jp .do_it

.DoEnemyFirst:
	call SetEnemyTurn
	call .do_it
	call SetPlayerTurn

.do_it
	callfar GetUserItem
	ld a, b
	cp HELD_RESTORE_PP
	jr nz, .quit
	ld hl, wPartyMon1PP
	ld a, [wCurBattleMon]
	call GetPartyLocation
	ld d, h
	ld e, l
	ld hl, wPartyMon1Moves
	ld a, [wCurBattleMon]
	call GetPartyLocation
	ldh a, [hBattleTurn]
	and a
	jr z, .wild
	ld de, wWildMonPP
	ld hl, wWildMonMoves
	ld a, [wBattleMode]
	dec a
	jr z, .wild
	ld hl, wOTPartyMon1PP
	ld a, [wCurOTMon]
	call GetPartyLocation
	ld d, h
	ld e, l
	ld hl, wOTPartyMon1Moves
	ld a, [wCurOTMon]
	call GetPartyLocation

.wild
	ld c, $0
.loop
	ld a, [hl]
	and a
	jr z, .quit
	ld a, [de]
	and PP_MASK
	jr z, .restore
	inc hl
	inc de
	inc c
	ld a, c
	cp NUM_MOVES
	jr nz, .loop

.quit
	ret

.restore
	; lousy hack
	ld a, [hl]
	push hl
	call GetMoveIndexFromID
	ld a, h
	if HIGH(SKETCH)
		cp HIGH(SKETCH)
	else
		and a
	endc
	ld a, l
	pop hl
	ld b, 5
	jr nz, .not_sketch
	cp LOW(SKETCH)
	jr nz, .not_sketch
	ld b, 1
.not_sketch
	ld a, [de]
	add b
	ld [de], a
	push bc
	push bc
	ld a, [hl]
	ld [wTempByteValue], a
	ld de, wBattleMonMoves - 1
	ld hl, wBattleMonPP
	ldh a, [hBattleTurn]
	and a
	jr z, .player_pp
	ld de, wEnemyMonMoves - 1
	ld hl, wEnemyMonPP
.player_pp
	inc de
	pop bc
	ld b, 0
	add hl, bc
	push hl
	ld h, d
	ld l, e
	add hl, bc
	pop de
	pop bc

	ld a, [wTempByteValue]
	cp [hl]
	jr nz, .skip_checks
	ldh a, [hBattleTurn]
	and a
	ld a, [wPlayerSubStatus5]
	jr z, .check_transform
	ld a, [wEnemySubStatus5]
.check_transform
	bit SUBSTATUS_TRANSFORMED, a
	jr nz, .skip_checks
	ld a, [de]
	add b
	ld [de], a
.skip_checks
	callfar GetUserItem
	ld a, [hl]
	ld [wNamedObjectIndexBuffer], a
	xor a
	ld [hl], a
	farcall GetPartymonItem
	ldh a, [hBattleTurn]
	and a
	jr z, .consume_item
	ld a, [wBattleMode]
	dec a
	jr z, .skip_consumption
	farcall GetOTPartymonItem

.consume_item
	xor a
	ld [hl], a

.skip_consumption
	call GetItemName
	call SwitchTurnCore2
	farcall ItemRecoveryAnim
	call SwitchTurnCore2
	ld hl, BattleText_UserRecoveredPPUsing
	jp StdBattleTextbox

HandleDefrost:
	ldh a, [hSerialConnectionStatus]
	cp USING_EXTERNAL_CLOCK
	jr z, .enemy_first
	call .do_player_turn
	jr .do_enemy_turn

.enemy_first
	call .do_enemy_turn
.do_player_turn
	ld a, [wBattleMonStatus]
	bit FRZ, a
	ret z

	ld a, [wPlayerJustGotFrozen]
	and a
	ret nz

	call BattleRandom
	cp 20 percent
	ret nc
	xor a
	ld [wBattleMonStatus], a
	ld a, [wCurBattleMon]
	ld hl, wPartyMon1Status
	call GetPartyLocation
	ld [hl], 0
	call UpdateBattleHuds
	call SetEnemyTurn
	ld hl, DefrostedOpponentText
	jp StdBattleTextbox

.do_enemy_turn
	ld a, [wEnemyMonStatus]
	bit FRZ, a
	ret z
	ld a, [wEnemyJustGotFrozen]
	and a
	ret nz
	call BattleRandom
	cp 20 percent
	ret nc
	xor a
	ld [wEnemyMonStatus], a

	ld a, [wBattleMode]
	dec a
	jr z, .wild
	ld a, [wCurOTMon]
	ld hl, wOTPartyMon1Status
	call GetPartyLocation
	ld [hl], 0
.wild

	call UpdateBattleHuds
	call SetPlayerTurn
	ld hl, DefrostedOpponentText
	jp StdBattleTextbox

HandleSafeguard:
	ldh a, [hSerialConnectionStatus]
	cp USING_EXTERNAL_CLOCK
	jr z, .player1
	call .CheckPlayer
	jr .CheckEnemy

.player1
	call .CheckEnemy
.CheckPlayer:
	ld a, [wPlayerScreens]
	bit SCREENS_SAFEGUARD, a
	ret z
	ld hl, wPlayerSafeguardCount
	dec [hl]
	ret nz
	res SCREENS_SAFEGUARD, a
	ld [wPlayerScreens], a
	xor a
	jr .print

.CheckEnemy:
	ld a, [wEnemyScreens]
	bit SCREENS_SAFEGUARD, a
	ret z
	ld hl, wEnemySafeguardCount
	dec [hl]
	ret nz
	res SCREENS_SAFEGUARD, a
	ld [wEnemyScreens], a
	ld a, $1

.print
	ldh [hBattleTurn], a
	ld hl, BattleText_SafeguardFaded
	jp StdBattleTextbox

HandleScreens:
	ldh a, [hSerialConnectionStatus]
	cp USING_EXTERNAL_CLOCK
	jr z, .Both
	call .CheckPlayer
	jr .CheckEnemy

.Both:
	call .CheckEnemy

.CheckPlayer:
	call SetPlayerTurn
	ld de, .Your
	call .Copy
	ld hl, wPlayerScreens
	ld de, wPlayerLightScreenCount
	jr .TickScreens

.CheckEnemy:
	call SetEnemyTurn
	ld de, .Enemy
	call .Copy
	ld hl, wEnemyScreens
	ld de, wEnemyLightScreenCount

.TickScreens:
	bit SCREENS_LIGHT_SCREEN, [hl]
	call nz, .LightScreenTick
	bit SCREENS_REFLECT, [hl]
	call nz, .ReflectTick
	ret

.Copy:
	ld hl, wStringBuffer1
	jp CopyName2

.Your:
	db "Your@"
.Enemy:
	db "Enemy@"

.LightScreenTick:
	ld a, [de]
	dec a
	ld [de], a
	ret nz
	res SCREENS_LIGHT_SCREEN, [hl]
	push hl
	push de
	ld hl, BattleText_MonsLightScreenFell
	call StdBattleTextbox
	pop de
	pop hl
	ret

.ReflectTick:
	inc de
	ld a, [de]
	dec a
	ld [de], a
	ret nz
	res SCREENS_REFLECT, [hl]
	ld hl, BattleText_MonsReflectFaded
	jp StdBattleTextbox

HandleRoost:
	ldh a, [hSerialConnectionStatus]
	cp USING_EXTERNAL_CLOCK
	jr z, .player1
	call .CheckPlayer
	jr .CheckEnemy

.player1
	call .CheckEnemy
.CheckPlayer:
	ld a, [wPlayerSubStatus5]
	res SUBSTATUS_ROOSTING, a
	ld [wPlayerSubStatus5], a
	ret
	
.CheckEnemy:
	ld a, [wEnemySubStatus5]
	res SUBSTATUS_ROOSTING, a
	ld [wEnemySubStatus5], a
	ret

HandleFutureSight:
	ldh a, [hSerialConnectionStatus]
	cp USING_EXTERNAL_CLOCK
	jr z, .enemy_first
	call SetPlayerTurn
	call .do_it
	call SetEnemyTurn
	jp .do_it

.enemy_first
	call SetEnemyTurn
	call .do_it
	call SetPlayerTurn

.do_it
	ld hl, wPlayerFutureSightCount
	ldh a, [hBattleTurn]
	and a
	jr z, .okay
	ld hl, wEnemyFutureSightCount

.okay
	ld a, [hl]
	and a
	ret z
	dec a
	ld [hl], a
	cp $1
	ret nz

	ld hl, BattleText_TargetWasHitByFutureSight
	call StdBattleTextbox

	ld a, BATTLE_VARS_MOVE
	call GetBattleVarAddr
	push af
	push hl
	ld hl, FUTURE_SIGHT
	call GetMoveIDFromIndex
	pop hl
	ld [hl], a

	callfar UpdateMoveData
	xor a
	ld [wAttackMissed], a
	ld [wAlreadyDisobeyed], a
	ld a, EFFECTIVE
	ld [wTypeModifier], a
	callfar DoMove
	call ResetDamage

	ld a, BATTLE_VARS_MOVE
	call GetBattleVarAddr
	pop af
	ld [hl], a

	call UpdateBattleMonInParty
	jp UpdateEnemyMonInParty

GetWeatherImage:
	ld a, [wBattleWeather]
	and a
	ret z
	ld de, RainWeatherImage
	lb bc, PAL_BATTLE_OB_BLUE, 4
	cp WEATHER_RAIN
	jr z, .done
	ld de, SunWeatherImage
	ld b, PAL_BATTLE_OB_YELLOW
	cp WEATHER_SUN
	jr z, .done
	ld de, SandstormWeatherImage
	ld b, PAL_BATTLE_OB_BROWN
	cp WEATHER_SANDSTORM
	jr z, .done
	ld de, HailWeatherImage
	ld b, PAL_BATTLE_OB_BLUE
	cp WEATHER_HAIL
	ret nz
	
.done
	push bc
	ld b, BANK(WeatherImages) ; c = 4
	ld hl, vTiles0
	call Request2bpp
	pop bc
	ld hl, wVirtualOAMSprite00
	ld de, .WeatherImageOAMData
.loop
	ld a, [de]
	inc de
	ld [hli], a
	ld a, [de]
	inc de
	ld [hli], a
	dec c
	ld a, c
	ld [hli], a
	ld a, b
	ld [hli], a
	jr nz, .loop
	ret

.WeatherImageOAMData
; positions are backwards since
; we load them in reverse order
	db $88, $1c ; y/x - bottom right
	db $88, $14 ; y/x - bottom left
	db $80, $1c ; y/x - top right
	db $80, $14 ; y/x - top left

GetTrainerBackpic:
; Load the player character's backpic (6x6) into VRAM starting from vTiles2 tile $31.

; Special exception for Dude.
	ld b, BANK(DudeBackpic)
	ld hl, DudeBackpic
	ld a, [wBattleType]
	cp BATTLETYPE_TUTORIAL
	jr z, .Decompress

; What gender are we?
	ld a, [wPlayerSpriteSetupFlags]
	bit PLAYERSPRITESETUP_FEMALE_TO_MALE_F, a
	jr nz, .Chris
	ld a, [wPlayerGender]
	bit PLAYERGENDER_FEMALE_F, a
	jr z, .Chris

; It's a girl.
	farcall GetKrisBackpic
	jp CopyBackpic

.Chris:
; It's a boy.
	ld b, BANK(ChrisBackpic)
	ld hl, ChrisBackpic

.Decompress:
	ld de, vTiles2 tile $31
	ld c, 7 * 7
	predef DecompressGet2bpp
	jp CopyBackpic

CopyBackpic:
	ldh a, [rSVBK]
	push af
	ld a, BANK(wDecompressScratch)
	ldh [rSVBK], a
	ld hl, vTiles0
	ld de, vTiles2 tile $31
	ldh a, [hROMBank]
	ld b, a
	ld c, $31
	call Get2bpp
	pop af
	ldh [rSVBK], a
	call .LoadTrainerBackpicAsOAM
	ld a, $31
	ldh [hGraphicStartTile], a
	hlcoord 2, 6
	lb bc, 6, 6
	predef PlaceGraphic
	ret

.LoadTrainerBackpicAsOAM:
	ld hl, wVirtualOAMSprite00
	xor a
	ldh [hMapObjectIndexBuffer], a
	ld b, 6
	ld e, (SCREEN_WIDTH + 1) * TILE_WIDTH
.outer_loop
	ld c, 3
	ld d, 8 * TILE_WIDTH
.inner_loop
	ld [hl], d ; y
	inc hl
	ld [hl], e ; x
	inc hl
	ldh a, [hMapObjectIndexBuffer]
	ld [hli], a ; tile id
	inc a
	ldh [hMapObjectIndexBuffer], a
	ld a, PAL_BATTLE_OB_PLAYER
	ld [hli], a ; attributes
	ld a, d
	add 1 * TILE_WIDTH
	ld d, a
	dec c
	jr nz, .inner_loop
	ldh a, [hMapObjectIndexBuffer]
	add $3
	ldh [hMapObjectIndexBuffer], a
	ld a, e
	add 1 * TILE_WIDTH
	ld e, a
	dec b
	jr nz, .outer_loop
	ret

CheckEnemyShininess::
	ld de, ENGINE_SHINY_PASSWORD
	farcall CheckEngineFlag
	jr c, .NoPassword

	call Random
	cp GIFT_SHINY_NUMERATOR
	ret nc
.Shiny
	ld hl, wEnemyMonForm
	ld a, [hl]
	or CAUGHT_SHINY_MASK
	ld [hl], a
	ret

.NoPassword
	call Random
	and a
	ret nz
	call Random
	cp SHINY_NUMERATOR
	jr c, .Shiny
	ret

SetPartyPokemonForm::
	ld hl, wPartyMon1Species
	ld a, [wPartyCount]
	dec a
	ld bc, PARTYMON_STRUCT_LENGTH
	call AddNTimes
	ld a, [hl]
	call GetPokemonIndexFromID
	jr FinishTaurosCheck

FrontFinishTaurosCheck::
	ld a, [wTempMonSpecies]
	call GetPokemonIndexFromID
	jr FinishTaurosCheck

FrontFinishUrsalunaCheck::
	ld a, [wTempMonSpecies]
	call GetPokemonIndexFromID
	jr FinishUrsalunaCheck

CurPartyTaurosCheck::
	ld a, [wCurPartySpecies]
	call GetPokemonIndexFromID
	jr FinishTaurosCheck

CurPartyUrsalunaCheck::
	ld a, [wCurPartySpecies]
	call GetPokemonIndexFromID
	jr FinishUrsalunaCheck

PaldeanTaurosCheck::
	ld a, [wCurSpecies]
	call GetPokemonIndexFromID
FinishTaurosCheck:
	ld a, l
	sub LOW(TAUROS_P)
	if HIGH(TAUROS_P) == 0
		or h
	else
		jr nz, .NotTauros
		ld a, h
		if HIGH(TAUROS_P) == 1
			dec a
		else
			cp HIGH(TAUROS_P)
		endc
	endc
	jr nz, .NotTauros
	scf
	ret
.NotTauros
	xor a
	ret

UrsalunaCheck::
	ld a, [wCurSpecies]
	call GetPokemonIndexFromID
FinishUrsalunaCheck:
	ld a, l
	sub LOW(URSALUNA)
	if HIGH(URSALUNA) == 0
		or h
	else
		jr nz, .NotUrsaluna
		ld a, h
		if HIGH(URSALUNA) == 1
			dec a
		else
			cp HIGH(URSALUNA)
		endc
	endc
	jr nz, .NotUrsaluna
	scf
	ret
.NotUrsaluna
	xor a
	ret

SetPokemonForm::
	ld a, [wTempEnemyMonSpecies]
	call GetPokemonIndexFromID
	ld a, l
	sub LOW(TAUROS_P)
	if HIGH(TAUROS_P) == 0
		or h
	else
		jr nz, .NotTauros
		ld a, h
		if HIGH(TAUROS_P) == 1
			dec a
		else
			cp HIGH(TAUROS_P)
		endc
	endc
	jr nz, .NotTauros
	ld a, [wBufferMonForm]
	and CAUGHT_FORM_1_MASK
	jr z, .Water
	ld hl, wEnemyMonForm
	ld a, [hl]
	or CAUGHT_FORM_1_MASK
	ld [hl], a
	ret

.Water
	ld a, [wBufferMonForm]
	and CAUGHT_FORM_2_MASK
	ret z
	ld hl, wEnemyMonForm
	ld a, [hl]
	or CAUGHT_FORM_2_MASK
	ld [hl], a
.NotTauros
	ret

SetTempMonTime::
	ld a, [wCurBattleMon]
	ld hl, wPartyMon1CaughtTime
	call GetPartyLocation
	ld a, [hl]
	ld [wTempMonCaughtTime], a
	ret

SetEnemyGender::
	ld a, [wEnemyMonForm]
	ld [wTempMonCaughtTime], a
	ret

BreakAttraction::
	ld hl, wPlayerSubStatus1
	res SUBSTATUS_IN_LOVE, [hl]
	ld hl, wEnemySubStatus1
	res SUBSTATUS_IN_LOVE, [hl]
	ret

SetChoiceLock::
	push bc
	callfar GetUserItem
	ld a, b
	cp HELD_CHOICE_BOOST
	jr nz, .done
	ld hl, wPlayerEncoreCount
	ldh a, [hBattleTurn]
	and a
	jr z, .GotEncoreCount
	ld hl, wEnemyEncoreCount
.GotEncoreCount
	ld a, -1 ; set encore count to 255
	ld [hl], a
	ld a, BATTLE_VARS_SUBSTATUS5
	call GetBattleVarAddr
	set SUBSTATUS_ENCORED, [hl]

.done
	pop bc
	ret

NewBattleMonStatus::
	xor a
	ld [wPlayerFlashFire], a
	ld [wPlayerBloodMoon], a
	ld [wLastPlayerCounterMove], a
	ld [wLastEnemyCounterMove], a
	ld [wLastPlayerMove], a
	ld hl, wPlayerSubStatus1
rept 4
	ld [hli], a
endr
	ld [hl], a
	ld hl, wPlayerUsedMoves
	ld [hli], a
	ld [hli], a
	ld [hli], a
	ld [hl], a
	ld [wPlayerDisableCount], a
	ld [wPlayerFuryCutterCount], a
	ld [wPlayerProtectCount], a
	ld [wPlayerRageCounter], a
	ld [wDisabledMove], a
	ld [wPlayerMinimized], a
	ld [wEnemyWrapCount], a
	ld [wPlayerWrapCount], a
	ld [wPlayerTurnsTaken], a
	ld hl, wEnemySubStatus5
	res SUBSTATUS_CANT_RUN, [hl]
	ret

StealthRocksCheck:
	call ToxicSpikesCheck
	call CheckNeutralGas
	jr z, .SkipMagicGuard
	call GetUserAbility
	cp MAGIC_GUARD
	ret z
.SkipMagicGuard
	ld hl, wPlayerStealthRocks
	ld de, wBattleMonType
	ldh a, [hBattleTurn]
	and a
	jr z, .ok
	ld hl, wEnemyStealthRocks
	ld de, wEnemyMonType
.ok
	ld a, [hl]
	and a
	ret z
	push de
	ld hl, BattleText_UserHurtByStealthRocksText
	call StdBattleTextbox
	pop de
	ld h, d
	ld l, e
	callfar CheckStealthRockTypeMatchup
	push de
	ld a, [wTypeMatchup]
	cp EFFECTIVE + 11
	jr nc, .StealthRock4
	cp EFFECTIVE + 1
	jr nc, .StealthRock2
	cp EFFECTIVE
	jr nc, .StealthRockDamage
	cp EFFECTIVE - 6
	jr nc, .StealthRockHalf

.StealthRockQuarterDamage
	call GetThirtySecondMaxHP
	jr .pop

.StealthRock4
	farcall GetHalfMaxHP
	jr .pop

.StealthRock2
	farcall GetQuarterMaxHP
	jr .pop

.StealthRockDamage
	farcall GetEighthMaxHP
	jr .pop

.StealthRockHalf
	farcall GetSixteenthMaxHP
.pop
	farcall SubtractHPFromTarget
	ldh a, [hBattleTurn]
	and a
	jr nz, .UpdateEnemy
	farcall UpdatePlayerHUD
	jr .FinishHUD

.UpdateEnemy
	farcall UpdateEnemyHUD
.FinishHUD
	call WaitBGMap
	pop de
	ret

GetThirtySecondMaxHP:
	farcall GetQuarterMaxHP
	; eighth result
	srl c
	srl c
	srl c
	; round up
	ld a, c
	and a
	jr nz, .ok
	inc c
.ok
	ret

ToxicSpikesCheck:
	ld a, BATTLE_VARS_STATUS
	call GetBattleVar
	or a
	ret nz
	ld hl, wPlayerToxicSpikes
	ld de, wBattleMonType
	ld bc, UpdatePlayerHUD
	ldh a, [hBattleTurn]
	and a
	jr z, .ok
	ld hl, wEnemyToxicSpikes
	ld de, wEnemyMonType
	ld bc, UpdateEnemyHUD
.ok
	ld a, [hl]
	and a
	ret z
	call CheckNeutralGas
	jr z, .SkipToxicSpikesAbility
	call GetUserAbility
	cp LEVITATE
	ret z
	cp IMMUNITY
	ret z
	cp MAGIC_GUARD
	ret z
	cp LEAF_GUARD
	jp z, .LeafGuard
.SkipToxicSpikesAbility
	ld a, [de]
	cp FLYING
	ret z
	cp STEEL
	ret z
	cp POISON
	jr z, .PoisonCheck
	inc de
	ld a, [de]
	cp FLYING
	ret z
	cp STEEL
	ret z
	cp POISON
	jr z, .Poison

;	push bc

	ld de, ANIM_PSN
	call Call_PlayBattleAnim2

	ld hl, wPlayerToxicSpikes
	ldh a, [hBattleTurn]
	and a
	jr z, .ok2
	ld hl, wEnemyToxicSpikes
.ok2
	ld a, [hl]
	and a
	cp 2
	jr z, .BadlyPoisoned

	ld hl, BattleText_UserPoisonedByToxicSpikes ; "hurt by SPIKES!"
	call StdBattleTextbox
	jr .FinishToxicSpikes

.BadlyPoisoned
	ld a, BATTLE_VARS_SUBSTATUS5
	call GetBattleVarAddr
	ldh a, [hBattleTurn]
	and a
	ld de, wPlayerToxicCount
	jr z, .ok4
	ld de, wEnemyToxicCount
.ok4
	set SUBSTATUS_TOXIC, [hl]
	xor a
	ld [de], a
	ld hl, BattleText_UserBadlyPoisonedByToxicSpikes ; "hurt by SPIKES!"
	call StdBattleTextbox
.FinishToxicSpikes
	call SwitchTurnCore2
	farcall PoisonOpponent
	call SwitchTurnCore2
	call RefreshBattleHuds
	ret
	pop hl
	call .hl

	jp WaitBGMap

.hl
	jp hl

.LeafGuard
	call GetEffectiveWeather
	cp WEATHER_SUN
	ret z
	jp .SkipToxicSpikesAbility

.PoisonCheck
	inc de
	ld a, [de]
	cp FLYING
	ret z
.Poison
	ld hl, wPlayerToxicSpikes
	ldh a, [hBattleTurn]
	and a
	jr z, .ok3
	ld hl, wEnemyToxicSpikes
.ok3
	xor a
	ld [hl], a
	ld hl, BattleText_DissipateToxicSpikes
	jp StdBattleTextbox

Call_PlayBattleAnim2:
	ld a, e
	ld [wFXAnimID], a
	ld a, d
	ld [wFXAnimID + 1], a
	call WaitBGMap
	predef_jump PlayBattleAnim

PlayVictoryMusic::
	call IsDepressedRival
	ret z
	push de
	ld de, MUSIC_NONE
	call PlayMusic
	call DelayFrame
	ld de, MUSIC_WILD_VICTORY
	ld a, [wBattleMode]
	dec a
	jr nz, .trainer_victory
	ld hl, wPayDayMoney
	ld a, [hli]
	or [hl]
	jr nz, .play_music
	ld a, [wBattleParticipantsNotFainted]
	and a
	jr z, .lost
	jr .play_music

.trainer_victory
	ld de, MUSIC_GYM_VICTORY
	call IsGymLeader
	jr c, .play_music

	ld de, MUSIC_GYM_VICTORY
	call IsVillainBoss
	jr c, .play_music
	ld de, MUSIC_TRAINER_VICTORY

.play_music
	call PlayMusic

.lost
	pop de
	ret

IsKantoGymLeader:
	ld hl, KantoGymLeaders
	jr IsGymLeaderCommon

IsDepressedRival:
	ld hl, DepressedRivals
	jr IsGymLeaderCommon

IsEliteFour:
	ld hl, EliteFour
	jr IsGymLeaderCommon

IsVillainBoss:
	ld hl, VillainBosses
	jr IsGymLeaderCommon

IsGymLeader:
	ld hl, GymLeaders
IsGymLeaderCommon:
	push de
	ld a, [wOtherTrainerClass]
	ld de, 1
	call IsInArray
	pop de
	ret

INCLUDE "data/trainers/leaders.asm"
