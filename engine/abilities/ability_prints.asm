; Gets our ability for the stats screen
CalcAbility_StatsScreen:
	; Preserve HL and BC
	push hl
	push bc

;	ld de, ENGINE_ABILITIES_OFF
;	farcall CheckEngineFlag
;	jr nc, .NoAbility

	; Target the relevant mon.
	ld hl, wTempMonSpecies
	ld a, [hl]
	ld bc, wTempMonCaughtAbility - wTempMonSpecies
	add hl, bc
	ld c, a
	call GetAbility
	pop bc
	pop hl
	ret

.NoAbility:
	ld a, NO_ABILITY
	pop bc
	pop hl
	ret

; Prints the ability for our stats screen
; Blended mix of code from Delta, MAE, and PC
PrintAbility:
	ld de, .AbilityString1
	hlcoord 1, 8
	call PlaceString
	call CalcAbility_StatsScreen
	ld hl, AbilityNames
	call GetNthString
	ld d, h
	ld e, l
	hlcoord 4, 9
	call PlaceString
	call CalcAbility_StatsScreen
	push bc
	ld bc, AbilityDescriptions
	ld l, a
	ld h, 0
	add hl, hl
	add hl, bc
	ld a, [hli]
	ld d, [hl]
	ld e, a
	pop bc
	hlcoord 1, 10
	jp PlaceString

.AbilityString1:
	db "Ability:@"
INCLUDE "data/abilities/names.asm"
INCLUDE "data/abilities/descriptions.asm"

FarLoadAbilityName::
	ld a, b
Ability_LoadAbilityName:
    ld hl, AbilityNames
    call GetNthString
    ld d, h
    ld e, l
    ld hl, wStringBuffer1
.loop
	ld a, [de]
	inc de
	ld [hli], a
	cp "@"
	jr nz, .loop
    ret

Load3Abilities::
	ld a, [wBaseAbility1]
	call LoadAbilityNameDex
	hlcoord 8, 6
	call PlaceString
	ld a, [wBaseAbility2]
	call LoadAbilityNameDex
	hlcoord 8, 7
	call PlaceString
	ld a, [wBaseAbility3]
	call LoadAbilityNameDex
	hlcoord 8, 8
	jp PlaceString

Load2Abilities::
	ld a, [wBaseAbility1]
	call LoadAbilityNameDex
	hlcoord 8, 6
	call PlaceString
	ld a, [wBaseAbility3]
	call LoadAbilityNameDex
	hlcoord 8, 7
	jp PlaceString

Load1Ability::
	ld a, [wBaseAbility1]
	call LoadAbilityNameDex
	hlcoord 8, 6
	jp PlaceString
	

LoadAbilityNameDex::
	ld hl, AbilityNames
	call GetNthString
	ld d, h
	ld e, l
	ret

AnimateUserAbility::
	ldh a, [hBattleTurn]
	and a
	jr z, AnimatePlayerAbility
	jr AnimateEnemyAbility

AnimateOppAbility::
	ldh a, [hBattleTurn]
	and a
	jr z, AnimateEnemyAbility
AnimatePlayerAbility::
	ldh a, [hBattleTurn]
	and a
	jr z, .Animate
	call BattleCommand_SwitchTurnAbilities
	call .Animate
	jp BattleCommand_SwitchTurnAbilities

.Animate:
	xor a
	ld a, [wPlayerAbility]
	call Ability_LoadAbilityName
	jr AnimateAbility

AnimateEnemyAbility::
	ldh a, [hBattleTurn]
	and a
	jr nz, .Animate
	call BattleCommand_SwitchTurnAbilities
	call .Animate
	jp BattleCommand_SwitchTurnAbilities

.Animate
	xor a
	ld a, [wEnemyAbility]
	call Ability_LoadAbilityName
AnimateAbility:
	ld hl, wStringBuffer1
	ld de, wStringBufferBattle
	ld bc, 19
	call CopyBytes
	farcall AnimateAbilityBanner
	ret
