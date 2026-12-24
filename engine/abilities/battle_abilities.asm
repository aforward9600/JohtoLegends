SetPlayerAbility::

	ld a, [wCurBattleMon]
	ld hl, wPartyMon1CaughtTime
	call GetPartyLocation
	ld a, [hl]
	ld [wBattleMonForm], a

	ld a, [wGBPrinterBrightness]
	cp OPT_PRINT_LIGHTEST
	jr nz, .NoAbility

	ld a, [wCurBattleMon]
	ld hl, wPartyMon1CaughtAbility
	call GetPartyLocation
	ld a, [wBattleMonSpecies]
	ld c, a
	call GetAbility
.FinishPlayerAbility:
	ld [wPlayerAbility], a
	ret

.NoAbility:
	ld a, NO_ABILITY
	jr .FinishPlayerAbility

SetEnemyAbility::

	ld a, [wBattleType]
	cp BATTLETYPE_SHINY
	jr z, .HiddenAbility

	ld a, [wInBattleTowerBattle]
	bit 0, a
	jr nz, .Ability1

	ld a, [wBattleMode]
	dec a
	jr z, .WildAbilities

	ld a, [wOtherTrainerType]
	bit TRAINERTYPE_ABILITY_F, a
	jr z, .Ability1
	ld a, [wCurOTMon]
	ld hl, wOTPartyMon1CaughtAbility
	call GetPartyLocation
	ld a, [hl]
	jr .FinishEnemyAbility

.Ability1
	xor a
	jr .FinishEnemyAbility

.WildAbilities
	call Random
	cp 10 percent + 1
	jr c, .HiddenAbility

	call Random
	cp 50 percent + 1
	jr c, .secondability

	xor a
	jr .FinishEnemyAbility

.secondability
	ld a, 1
	jr .FinishEnemyAbility

.HiddenAbility
	ld a, 2
.FinishEnemyAbility
	ld [wEnemyMonAbility], a
	ld a, [wGBPrinterBrightness]
	cp OPT_PRINT_LIGHTEST
	jr nz, .NoAbility
	ld hl, wEnemyMonAbility
	ld a, [wEnemyMonSpecies]
	ld c, a
	call GetAbility
.FullyFinishEnemyAbility:
	ld [wEnemyAbility], a
	ret

.NoAbility:
	ld a, NO_ABILITY
	jr .FullyFinishEnemyAbility

SentOutAbilityBoth::
; Both sides' entrance abilities activate, fastest first.
	call ClearPendingAbilities
	call CalcBothBattleStats
	ld de, wBattleMonSpeed
	ld hl, wEnemyMonSpeed
	ld c, 2
	call CompareBytes
	jr z, .speed_tie
	jr nc, .player_goes_first
.enemy_goes_first
	call SetEnemyTurn
	call UserEntranceAbility
	call SetPlayerTurn
	jp UserEntranceAbility

.player_goes_first
	call SetPlayerTurn
	call UserEntranceAbility
	call SetEnemyTurn
	call UserEntranceAbility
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

ClearPendingAbilities:
	xor a
	ld [wPlayerMonFainted], a
	ld [wEnemyMonFainted], a
	ret

SentOutAbility::
; The turn must be set to the side that sent out a Pokemon.
	ld a, [wBothPokemonFainted]
	cp $1
	ret z
; If the other side used U-Turn to knock out this side's last Pokemon,
; its own entrance ability is still waiting for a target.
	ld a, [wPlayerMonFainted]
	ld b, a
	ldh a, [hBattleTurn]
	and a
	jr z, .got_pending
	ld a, [wEnemyMonFainted]
	ld b, a
.got_pending
	ld a, b
	and a
	jr nz, SentOutAbilityBoth
	call ClearPendingAbilities
; Stats were loaded before the new ability and substatuses were set
	call CalcBothBattleStats
	; fallthrough

UserEntranceAbility:
	call GetUserAbility
	cp NEUTRAL_GAS
	jp z, UserNeutralGas
	call CheckNeutralGas
	ret z
	call GetUserAbility
	ld de, 3
	ld hl, .FirstAbilities
	call IsInArray
	jp nc, .NoFirstAbility
	inc hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

.FirstAbilities:
	dbw INTIMIDATE,       .Intimidate
	dbw TRACE,            .Trace
	dbw MOLD_BREAKER,     .MoldBreaker
	dbw PRESSURE,         .Pressure
	dbw SCREEN_CLEAN,     .ScreenClean
	dbw FRISK,            .Frisk
	dbw UNNERVE,          .Unnerve
	dbw CLOUD_NINE,       .CloudNine
	dbw DROUGHT,          .Drought
	dbw SNOW_WARNING,     .SnowWarning
	dbw DRIZZLE,          .Drizzle
	dbw SANDSTREAM,       .Sandstream
	dbw DOWNLOAD,         .Download
	dbw SLOW_START,       .SlowStart
	dbw IMPOSTER,         .Imposter
	db -1

.Intimidate:
	xor a
	ld [wEffectFailed], a
	ld [wAttackMissed], a
	call CheckSubstituteOpp
	ret nz
	call AnimateUserAbility
	call GetTargetAbility
	ld hl, NoIntimidateAbilities
	ld de, 1
	call IsInArray
	jr c, .IntimidateBlocked
	ld a, BATTLE_VARS_SUBSTATUS4_OPP
	call GetBattleVar
	bit SUBSTATUS_MIST, a
	jr nz, .IntimidateMist
	farcall BattleCommand_AttackDown
	farcall BattleCommand_StatDownMessage
; Don't react to a drop that didn't happen
	ld a, [wFailedMessage]
	and a
	jp nz, ResetAllMisses
	call GetTargetAbility
	cp RATTLED
	jp z, RattledAbility
	cp DEFIANT
	jp z, DefiantAbility
	cp COMPETITIVE
	ret nz
	jp CompetitiveAbility

.IntimidateBlocked:
	call AnimateOppAbility
	ld hl, AttackNotLoweredText
	jp StdBattleTextbox

.IntimidateMist:
	ld hl, ProtectedByMistText
	jp StdBattleTextbox

.Trace:
	call GetTargetAbility
	cp TRACE
	ret z
	cp NEUTRAL_GAS
	ret z
	cp IMPOSTER
	ret z
	cp ALCHEMY_POWER
	ret z
	call AnimateUserAbility
	ldh a, [hBattleTurn]
	and a
	jr z, .PlayerTrace
	ld a, [wPlayerAbility]
	ld [wEnemyAbility], a
	call Ability_LoadAbilityName
	ld a, b
	and a
	ld hl, EnemyTraceText
	call StdBattleTextbox
	jp UserEntranceAbility

.PlayerTrace:
	ld a, [wEnemyAbility]
	ld [wPlayerAbility], a
	call Ability_LoadAbilityName
	ld a, b
	and a
	ld hl, PlayerTraceText
	call StdBattleTextbox
	jp UserEntranceAbility

.MoldBreaker:
	call AnimateUserAbility
	ld hl, BattleText_MoldBreaker
	jp StdBattleTextbox

.Pressure:
	call AnimateUserAbility
	ld hl, PressureText
	jp StdBattleTextbox

.ScreenClean:
	ld hl, wPlayerScreens
	ld a, [wEnemyScreens]
	or [hl]
	and 1 << SCREENS_REFLECT | 1 << SCREENS_LIGHT_SCREEN
	ret z
	res SCREENS_REFLECT, [hl]
	res SCREENS_LIGHT_SCREEN, [hl]
	ld hl, wEnemyScreens
	res SCREENS_REFLECT, [hl]
	res SCREENS_LIGHT_SCREEN, [hl]
	call AnimateUserAbility
	ld hl, ScreenCleanText
	jp StdBattleTextbox

.Frisk:
	farcall GetOpponentItem
	ld a, [hl]
	and a
	ret z
	call AnimateUserAbility
	farcall GetOpponentItem
	ld a, [hl]
	ld [wNamedObjectIndexBuffer], a
	call GetItemName
	call MoveDelayAbility
	ld hl, FriskText
	jp StdBattleTextbox

.Unnerve:
	call AnimateUserAbility
	ld hl, UnnerveText
	jp StdBattleTextbox

.CloudNine:
	call AnimateUserAbility
	ld hl, CloudNineText
	jp StdBattleTextbox

.Drought:
	ld a, [wBattleWeather]
	cp WEATHER_SUN
	ret z
	call AnimateUserAbility
	ld a, WEATHER_SUN
	ld [wBattleWeather], a
	ld a, 5
	ld [wWeatherCount], a
	call CalcBothBattleStats
	ld de, ANIM_IN_SUN
	farcall FarPlayBattleAnimation
	ld hl, SunGotBrightText
	jp StdBattleTextbox

.SnowWarning:
	ld a, [wBattleWeather]
	cp WEATHER_HAIL
	ret z
	call AnimateUserAbility
	ld a, WEATHER_HAIL
	ld [wBattleWeather], a
	ld a, 5
	ld [wWeatherCount], a
	call CalcBothBattleStats
	ld de, ANIM_IN_HAIL
	farcall FarPlayBattleAnimation
	ld hl, HailStartsText
	jp StdBattleTextbox

.Drizzle:
	ld a, [wBattleWeather]
	cp WEATHER_RAIN
	ret z
	call AnimateUserAbility
	ld a, WEATHER_RAIN
	ld [wBattleWeather], a
	ld a, 5
	ld [wWeatherCount], a
	call CalcBothBattleStats
	ld de, ANIM_IN_RAIN
	farcall FarPlayBattleAnimation
	ld hl, DownpourText
	jp StdBattleTextbox

.Sandstream:
	ld a, [wBattleWeather]
	cp WEATHER_SANDSTORM
	ret z
	call AnimateUserAbility
	ld a, WEATHER_SANDSTORM
	ld [wBattleWeather], a
	ld a, 5
	ld [wWeatherCount], a
	call CalcBothBattleStats
	ld de, ANIM_IN_SANDSTORM
	farcall FarPlayBattleAnimation
	ld hl, SandstormBrewedText
	jp StdBattleTextbox

.SlowStart:
	call AnimateUserAbility
	ld a, BATTLE_VARS_SUBSTATUS4
	call GetBattleVarAddr
	set SUBSTATUS_SLOW_START, [hl]
	ld a, 5
	push af
	ldh a, [hBattleTurn]
	and a
	jr z, .PlayerSlowStart
	pop af
	ld [wEnemySlowStartCount], a
	jr .FinishSlowStart

.PlayerSlowStart:
	pop af
	ld [wPlayerSlowStartCount], a
.FinishSlowStart:
	call CalcBothBattleStats
	call MoveDelayAbility
	ld hl, SlowStartText
	jp StdBattleTextbox

.Imposter:
	call AnimateUserAbility
	ld de, ANIM_IMPOSTER
	farcall FarPlayBattleAnimation
	farcall BattleCommand_Transform
	ld a, 2
	ld [wEnemyBackupAbility], a
	jr .NoFirstAbility

.Download:
	xor a
	ld [wEffectFailed], a
	ld [wAttackMissed], a
	call AnimateUserAbility
	farcall BattleCommand_SpecialAttackUp
	farcall BattleCommand_StatUpMessage
.NoFirstAbility:
	ret

INCLUDE "data/abilities/no_intimidate_abilities.asm"

UserNeutralGas:
	call AnimateUserAbility
	call MoveDelayAbility
	ld hl, NeutralGasText
	jp StdBattleTextbox

MoveDelayAbility:
; movedelay
; Wait 40 frames.
	ld c, 40
	jp DelayFrames

RattledAbility:
	call AnimateOppAbility
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_SpeedUp
	farcall BattleCommand_StatUpMessage
	jp BattleCommand_SwitchTurnAbilities

JustifiedAbility:
	call AnimateOppAbility
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_AttackUp
	farcall BattleCommand_StatUpMessage
	jp BattleCommand_SwitchTurnAbilities

DefiantAbility:
	call AnimateOppAbility
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_AttackUp2
	farcall BattleCommand_StatUpMessage
	jp BattleCommand_SwitchTurnAbilities

CompetitiveAbility:
	call AnimateOppAbility
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_SpecialAttackUp2
	farcall BattleCommand_StatUpMessage
	jp BattleCommand_SwitchTurnAbilities

CheckContactAbilities:
	call CheckNeutralGas
	ret z
	call CheckSubstituteOpp
	ret nz
; The hit that breaks a Substitute doesn't touch the target either
	ld a, [wSubstituteBroke]
	and a
	ret nz
; The move's own effect chance (e.g. Bite's flinch) mustn't block abilities,
; but it's still needed afterwards
	ld a, [wEffectFailed]
	push af
	xor a
	ld [wEffectFailed], a
	call .CheckAbilities
	pop bc
	ld a, b
	ld [wEffectFailed], a
; A stat that couldn't change isn't a miss. Don't use xor a, carry is returned
	ld a, 0
	ld [wAttackMissed], a
	ret

.CheckAbilities:
	call GetTargetAbility
	cp CURSED_BODY
	jp z, .cursedbody
	cp RATTLED
	jp z, .rattled
	cp JUSTIFIED
	jp z, .justified
	cp WEAK_ARMOR
	jp z, .weakarmor
.AfterCursedBody
	cp STENCH
	jr z, .Stench
	call CheckContactMove
	ret nc
	call CheckIfHPIsZeroAbilitiesFoe
	jr z, .ReconveneContact
	call GetUserAbility
	cp POISON_TOUCH
	jr z, .PoisonTouch
.ReconveneContact:
	call GetTargetAbility
	ld de, 3
	ld hl, .ContactAbilities
	call IsInArray
	jp nc, .NoContactAilities
	inc hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

.PoisonTouch:
	ld b, POISON
	call CheckIfTargetIsGivenTypeAbility
	jr z, .ReconveneContact
	ld b, STEEL
	call CheckIfTargetIsGivenTypeAbility
	jr z, .ReconveneContact
	call GetTargetAbility
	cp SHIELD_DUST
	jr z, .ReconveneContact
	cp IMMUNITY
	jr z, .ReconveneContact
	cp LEAF_GUARD
	call z, .LeafGuard
	jr z, .ReconveneContact
	call CheckSubstituteOpp
	jr nz, .ReconveneContact
; SafeguardAbilities checks the user's side. SwitchTurn preserves flags
	call SwitchTurn
	call SafeguardAbilities
	call SwitchTurn
	jr nz, .ReconveneContact
	call BattleRandom
	cp 30 percent + 1
	jr nc, .ReconveneContact
	ld a, BATTLE_VARS_STATUS_OPP
	call GetBattleVar
	and a
	jr nz, .ReconveneContact
	call AnimateUserAbility
	farcall BattleCommand_PoisonTarget
	jr .ReconveneContact

.Stench:
	call GetTargetAbility
	cp SHIELD_DUST
	jr z, .ReconveneContact
	cp INNER_FOCUS
	jr z, .ReconveneContact
	call BattleRandom
	cp 10 percent + 1
	jr nc, .ReconveneContact
	farcall BattleCommand_FlinchTarget
	jr .ReconveneContact

.cursedbody:
	call BattleRandom
	cp 30 percent + 1
	jp nc, .AfterCursedBody
	call AnimateOppAbility
	call BattleCommand_SwitchTurnAbilities
	farcall CursedBodyAbility
	call BattleCommand_SwitchTurnAbilities
	jp .AfterCursedBody

.rattled:
	call CheckMoveTypeAbilities
	cp BUG
	jr z, .ActivateRattle
	cp DARK
	jr z, .ActivateRattle
	cp GHOST
	jp nz, .AfterCursedBody
.ActivateRattle
	call CheckIfHPIsZeroAbilitiesFoe
	jp z, .AfterCursedBody
	call RattledAbility
	jp .AfterCursedBody

.justified:
	call CheckMoveTypeAbilities
	cp DARK
	jp nz, .AfterCursedBody
	call CheckIfHPIsZeroAbilitiesFoe
	jp z, .AfterCursedBody
	call JustifiedAbility
	jp .AfterCursedBody

.weakarmor:
; Any physical hit activates it, not just contact
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp SPECIAL
	jp nc, .AfterCursedBody
	call CheckIfHPIsZeroAbilitiesFoe
	jp z, .AfterCursedBody
	call .WeakArmor
	jp .AfterCursedBody

.ContactAbilities:
	dbw STATIC,       .Static
	dbw POISON_POINT, .PoisonPoint
	dbw FLAME_BODY,   .FlameBody
	dbw ROUGH_SKIN,   .RoughSkin
	dbw CUTE_CHARM,   .CuteCharm
	dbw EFFECT_SPORE, .EffectSpore
	dbw PERISH_BODY,  .PerishBody
	dbw AFTERMATH,    .Aftermath
	dbw PICKPOCKET,   .Pickpocket
	dbw TANGLING_HAIR, .TanglingHair
	db -1

.TanglingHair:
	call BattleCommand_SwitchTurnAbilities
; BattleCommand_SpeedDown would end the attacker's move if Clear Body blocked it
	call GetTargetAbility
	cp CLEAR_BODY
	jr z, .TanglingHairBlocked
	farcall BattleCommand_SpeedDown
	call AnimateUserAbility
	farcall BattleCommand_StatDownMessage
	jp BattleCommand_SwitchTurnAbilities

.TanglingHairBlocked:
	call AnimateUserAbility
	call PreventAbilityText
	jp BattleCommand_SwitchTurnAbilities

.TanglingHairContrary:
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_SpeedUp
	farcall BattleCommand_StatUpMessage
	call BattleCommand_SwitchTurnAbilities
	ld hl, TanglingHairContraryText
	jp StdBattleTextbox

.Static
	ld b, ELECTRIC
	call CheckIfUserIsGivenTypeAbility
	ret z
	call SafeguardAbilities
	ret nz
	call GetUserAbility
	cp LIMBER
	ret z
	cp LEAF_GUARD
	call z, .LeafGuard
	ret z
	call BattleRandom
	cp 30 percent + 1
	ret nc
	call CheckUserStatus
	ret nz
	call AnimateOppAbility
	call BattleCommand_SwitchTurnAbilities
	farcall FinishParalysis
	call SynchronizeParalyzeCheck
	farcall UseHeldStatusHealingItem
	jp BattleCommand_SwitchTurnAbilities

.PoisonPoint:
	ld b, POISON
	call CheckIfUserIsGivenTypeAbility
	ret z
	ld b, STEEL
	call CheckIfUserIsGivenTypeAbility
	ret z
	call SafeguardAbilities
	ret nz
	call GetUserAbility
	cp IMMUNITY
	ret z
	cp LEAF_GUARD
	call z, .LeafGuard
	ret z
	call BattleRandom
	cp 30 percent + 1
	ret nc
	call CheckUserStatus
	ret nz
	call AnimateOppAbility
	call BattleCommand_SwitchTurnAbilities
	farcall PoisonOpponent
	ld de, ANIM_PSN
	farcall PlayOpponentBattleAnim
	call RefreshBattleHuds
	ld hl, WasPoisonedText
	call StdBattleTextbox
	call SynchronizePoisonCheck
	farcall UseHeldStatusHealingItem
	jp BattleCommand_SwitchTurnAbilities

.LeafGuard:
	ld a, [wBattleWeather]
	cp WEATHER_SUN
	ret

.FlameBody:
	ld b, FIRE
	call CheckIfUserIsGivenTypeAbility
	ret z
	call SafeguardAbilities
	ret nz
	call GetUserAbility
	cp WATER_VEIL
	ret z
	cp LEAF_GUARD
	call z, .LeafGuard
	ret z
	call BattleRandom
	cp 30 percent + 1
	ret nc
	call CheckUserStatus
	ret nz
	call AnimateOppAbility
	call BattleCommand_SwitchTurnAbilities
	farcall BurnOpponent
	ld hl, WasBurnedText
	call StdBattleTextbox
	call SynchronizeBurnCheck
	farcall UseHeldStatusHealingItem
	jp BattleCommand_SwitchTurnAbilities

.EffectSpore:
	call GetUserAbility
	cp OVERCOAT
	ret z
	cp LEAF_GUARD
	call z, .LeafGuard
	ret z
	call SafeguardAbilities
	ret nz
	call BattleCommand_SwitchTurnAbilities
	call BattleRandom
	cp 30 percent + 1
	jp nc, BattleCommand_SwitchTurnAbilities
	ld a, BATTLE_VARS_STATUS_OPP
	call GetBattleVar
	and a
	jp nz, BattleCommand_SwitchTurnAbilities
	call BattleRandom
	cp 33 percent + 1
	jr c, .EffectSporePoison
	call BattleRandom
	cp 50 percent + 1
	jr c, .EffectSporeSleep
	ld b, ELECTRIC
	call CheckIfTargetIsGivenTypeAbility
	jp z, BattleCommand_SwitchTurnAbilities
	call GetTargetAbility
	cp LIMBER
	jp z, BattleCommand_SwitchTurnAbilities
	call AnimateUserAbility
	farcall BattleCommand_ParalyzeTarget
	jr .FinishEffectSpore

.EffectSporePoison:
	ld b, POISON
	call CheckIfTargetIsGivenTypeAbility
	jp z, BattleCommand_SwitchTurnAbilities
	ld b, STEEL
	call CheckIfTargetIsGivenTypeAbility
	jp z, BattleCommand_SwitchTurnAbilities
	call GetTargetAbility
	cp IMMUNITY
	jp z, BattleCommand_SwitchTurnAbilities
	call AnimateUserAbility
	farcall BattleCommand_PoisonTarget
	jr .FinishEffectSpore

.EffectSporeSleep:
	call GetTargetAbility
	cp VITAL_SPIRIT
	jp z, BattleCommand_SwitchTurnAbilities
	cp INSOMNIA
	jp z, BattleCommand_SwitchTurnAbilities
	call AnimateUserAbility
	farcall BattleCommand_SleepHit
.FinishEffectSpore:
	jp BattleCommand_SwitchTurnAbilities

.RoughSkin:
	call GetUserAbility
	cp MAGIC_GUARD
	ret z
	call AnimateOppAbility
	farcall GetEighthMaxHP
	farcall SubtractHPFromUser
	ld hl, RoughSkinText
	call StdBattleTextbox
	jp CheckFaintAbilities

.PerishBody:
	ld hl, wPlayerSubStatus1
	ld de, wEnemySubStatus1
	bit SUBSTATUS_PERISH, [hl]
	jr z, .ok

	ld a, [de]
	bit SUBSTATUS_PERISH, a
	jp nz, .NoContactAilities

.ok:
	bit SUBSTATUS_PERISH, [hl]
	jr nz, .enemy

	set SUBSTATUS_PERISH, [hl]
	ld a, 4
	ld [wPlayerPerishCount], a

.enemy
	ld a, [de]
	bit SUBSTATUS_PERISH, a
	jr nz, .done

	set SUBSTATUS_PERISH, a
	ld [de], a
	ld a, 4
	ld [wEnemyPerishCount], a

.done
	call AnimateOppAbility
	ld de, ANIM_PERISH_BODY
	farcall FarPlayBattleAnimation
	ld hl, StartPerishText
	jp StdBattleTextbox

.Aftermath:
; Only activates if the hit knocked out the ability's holder
	call CheckIfHPIsZeroAbilitiesFoe
	ret nz
	call GetUserAbility
	cp DAMP
	ret z
	cp MAGIC_GUARD
	ret z
	call AnimateOppAbility
	farcall GetQuarterMaxHP
	farcall SubtractHPFromUser
	ld hl, AftermathText
	call StdBattleTextbox
	jp CheckFaintAbilities

.CuteCharm:
	call BattleRandom
	cp 30 percent + 1
	ret nc
	call GetUserAbility
	cp OBLIVIOUS
	ret z
	call BattleCommand_SwitchTurnAbilities
	farcall CheckOppositeGender
	jp c, BattleCommand_SwitchTurnAbilities
	ld a, BATTLE_VARS_SUBSTATUS1_OPP
	call GetBattleVarAddr
	bit SUBSTATUS_IN_LOVE, [hl]
	jp nz, BattleCommand_SwitchTurnAbilities
	set SUBSTATUS_IN_LOVE, [hl]
	call BattleCommand_SwitchTurnAbilities
	call AnimateOppAbility
	ld de, ANIM_IN_LOVE
	farcall FarPlayBattleAnimation
	ld hl, CuteCharmText
	jp StdBattleTextbox

.WeakArmor:
	call AnimateOppAbility
; LowerStatPop lowers the stat of whoever's turn it is
	call BattleCommand_SwitchTurnAbilities
	ld b, DEFENSE
	farcall LowerStatPop
	ld a, [wFailedMessage]
	and a
	jr nz, .TrySpeedUp
	ld de, ANIM_PLAYER_STAT_DOWN
	farcall Call_PlayBattleAnim
	call BattleCommand_SwitchTurnAbilities
	ld hl, WeakArmorDefenseText
	call StdBattleTextbox
	call BattleCommand_SwitchTurnAbilities
.TrySpeedUp
	farcall BattleCommand_SpeedUp2
	farcall BattleCommand_StatUpMessage
	jp BattleCommand_SwitchTurnAbilities

.Pickpocket:
; Carry means the attacker fainted, so don't use CheckFaintTargetAbilities
	call CheckIfHPIsZeroAbilitiesFoe
	ret z
	call GetUserAbility
	cp STICKY_HOLD
	ret z
	ldh a, [hBattleTurn]
	and a
	ld hl, wBattleMonItem
	ld de, wEnemyMonItem
	jr z, .got_items
	ld hl, wEnemyMonItem
	ld de, wBattleMonItem
.got_items
; The ability's holder can't already have an item
	ld a, [de]
	and a
	ret nz
	ld a, [hl]
	and a
	ret z
; Can't steal mail
	ld d, a
	farcall ItemIsMail
	jr nc, .steal_item
	and a ; clear carry
	ret

.steal_item
	call AnimateOppAbility
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_Thief
	call BattleCommand_SwitchTurnAbilities
.NoContactAilities:
	ret

CheckContactMove:
; Returns carry if the user's current move makes contact
; Use the move struct, since the AI scores moves without setting wCurEnemyMove
	ld a, BATTLE_VARS_MOVE_ANIM
	call GetBattleVar
	push af
	ld hl, NoContactMoves
	call CheckMoveInListAbilities
	jr c, .no_contact
	pop af
	ld hl, SpecialContactMoves
	call CheckMoveInListAbilities
	ret c
; Any other physical move makes contact
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp SPECIAL
	ret

.no_contact
	pop af
	and a
	ret

NoContactMoves:
	dw BARRAGE
	dw BONE_CLUB
	dw BONE_RUSH
	dw BONEMERANG
	dw BULLDOZE
	dw BULLET_SEED
	dw EARTHQUAKE
	dw EGG_BOMB
	dw EXPLOSION
	dw FISSURE
	dw GUNK_SHOT
	dw ICE_SHARD
	dw ICICLE_CRASH
	dw ICICLE_SPEAR
	dw MAGNITUDE
	dw METEOASSAULT
	dw PAY_DAY
	dw PETAL_BLIZZ
	dw PIN_MISSILE
	dw POISON_STING
	dw PRESENT
	dw PSYCHO_CUT
	dw RAGING_FURY
	dw RAZOR_LEAF
	dw ROCK_BLAST
	dw ROCK_SLIDE
	dw ROCK_THROW
	dw ROCK_TOMB
	dw ROCK_WRECKER
	dw SACRED_FIRE
	dw SAND_TOMB
	dw SEED_BOMB
	dw SELFDESTRUCT
	dw SHADOW_BONE
	dw SKY_ATTACK
	dw SPIKE_CANNON
	dw STONE_EDGE
	dw TWINEEDLE
if DEF(_NOPSS)
; Physical by type in this build, but still not contact
	dw ACID
	dw ACID_SPRAY
	dw AEROBLAST
	dw AIR_CUTTER
	dw AIR_SLASH
	dw ANCIENTPOWER
	dw AURA_SPHERE
	dw BELCH
	dw BUG_BUZZ
	dw DARK_PULSE
	dw EARTH_POWER
	dw ECHOED_VOICE
	dw FLASH_CANNON
	dw FOCUS_BLAST
	dw GUST
	dw HURRICANE
	dw HYPER_BEAM
	dw HYPER_VOICE
	dw JURASSICBEAM
	dw MIRROR_SHOT
	dw MUD_BOMB
	dw MUD_SHOT
	dw MUD_SLAP
	dw POWER_GEM
	dw RAZOR_WIND
	dw ROUND_M
	dw SIGNAL_BEAM
	dw SIGNAL_WAVE
	dw SILVER_WIND
	dw SLUDGE
	dw SLUDGE_BOMB
	dw SLUDGE_WAVE
	dw SMOG
	dw SNARL
	dw SNORE
	dw SONICBOOM
	dw SWIFT
	dw TRI_ATTACK
	dw VENOSHOCK
endc
	dw -1

SpecialContactMoves:
	dw GRASS_KNOT
	dw DRAININGKISS
	dw PETAL_DANCE
if DEF(_NOPSS)
; Special by type in this build, but still contact
	dw AQUA_JET
	dw AQUA_TAIL
	dw ASTONISH
	dw AVALANCHE
	dw BLAZE_KICK
	dw CLAMP
	dw CRABHAMMER
	dw DOUBLESLAP
	dw DRACO_FANG
	dw DRAGON_CLAW
	dw DRAGON_RUSH
	dw DRAGON_TAIL
	dw DUAL_CHOP
	dw FIRE_FANG
	dw FIRE_PUNCH
	dw FLAME_CHARGE
	dw FLAME_WHEEL
	dw FLARE_BLITZ
	dw ICE_FANG
	dw ICE_PUNCH
	dw LEAF_BLADE
	dw LICK
	dw NEEDLE_ARM
	dw NUZZLE
	dw OUTRAGE
	dw PIXIE_PUNCH
	dw PLAY_ROUGH
	dw POWER_WHIP
	dw PSYSHIELD
	dw SHADOW_CLAW
	dw SHADOW_PUNCH
	dw SHADOW_SNEAK
	dw SOLAR_BLADE
	dw SPARK
	dw THUNDERPUNCH
	dw THUNDER_FANG
	dw VINE_WHIP
	dw VOLT_TACKLE
	dw WATERFALL
	dw WAVE_CRASH
	dw WILD_CHARGE
	dw WOOD_HAMMER
	dw ZEN_HEADBUTT
endc
	dw -1

CheckUserStatus:
	ld a, BATTLE_VARS_STATUS
	call GetBattleVar
	and a
	ret

CheckBoostingAbilities:
	call CheckNeutralGas
	ret z
	call GetUserAbility
	cp MOLD_BREAKER
	jr z, .AfterMarvelScale
	call GetTargetAbility
	cp MARVEL_SCALE
	jp z, .MarvelScale
	cp THICK_FAT
	jp z, .ThickFat
	cp DRY_SKIN
	jp z, .DrySkin
	cp HEAT_PROOF
	jp z, .HeatProof
	cp MULTISCALE
	jp z, .Multiscale
.AfterMarvelScale
	call GetUserAbility
	ld de, 3
	ld hl, .BoostingAbilities
	call IsInArray
	jp nc, .NoBoostingAbilities
	inc hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

.BoostingAbilities:
	dbw GUTS,            .Guts
	dbw SHARPNESS,       .Sharpness
	dbw OVERGROW,        .Overgrow
	dbw BLAZE,           .Blaze
	dbw TORRENT,         .Torrent
	dbw RECKLESS,        .Reckless
	dbw SAND_FORCE,      .SandForce
	dbw IRON_FIST,       .IronFist
	dbw SWARM,           .Swarm
	dbw TECHNICIAN,      .Technician
	dbw RIVALRY,         .Rivalry
	dbw HUSTLE,          .Hustle
	dbw PIXILATE,        .Pixilate
	dbw HUGE_POWER,      .HugePower
	dbw REFRIGERATE,     .Refrigerate
	dbw ANALYTIC,        .Analytic
	dbw TRANSISTOR,      .Transistor
	dbw DRAGONS_MAW,     .DragonsMaw
	dbw TOUGH_CLAWS,     .ToughClaws
	dbw STRONG_JAW,      .StrongJaw
	dbw MEGA_LAUNCHER,   .MegaLauncher
	dbw SOLAR_POWER,     .SolarPower
	dbw GALVANIZE,       .Galvanize
	dbw STEELY_SPIRIT,   .SteelySpirit
	dbw BERSERK,         .Berserk
	dbw PURE_POWER,      .HugePower
	dbw FLASH_FIRE,      .FlashFire
	dbw SHEER_FORCE,     .SheerForce
	db -1

.Guts:
	ld a, BATTLE_VARS_STATUS
	call GetBattleVar
	and 1 << PSN | 1 << BRN | 1 << PAR
	ret z
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp SPECIAL
	ret nc
	jp FiftyPercentBoost

.ToughClaws:
	call CheckContactMove
	ret nc
	jp ThirtyPercentBoost

.StrongJaw:
	ld hl, StrongJawMoves
	jr .NextMoveBoost

.MegaLauncher:
	ld hl, MegaLauncherMoves
	jr .NextMoveBoost

.Sharpness:
	ld hl, SharpnessMoves
.NextMoveBoost
; Use the move struct, since the AI scores moves without setting wCurEnemyMove
	ld a, BATTLE_VARS_MOVE_ANIM
	call GetBattleVar
	call CheckMoveInListAbilities
	ret nc
	jp FiftyPercentBoost

.MarvelScale:
	ld a, BATTLE_VARS_STATUS_OPP
	call GetBattleVar
	or a
	ret z
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp SPECIAL
	ret nc
	call FiftyPercentNerf
	jp .AfterMarvelScale

.ThickFat:
	call CheckMoveTypeAbilities
	cp FIRE
	jr z, .ThickFatNerf
	cp ICE
	jr z, .ThickFatNerf
	jp .AfterMarvelScale

.ThickFatNerf:
	call FiftyPercentNerf
	jp .AfterMarvelScale

.DrySkin:
	call CheckMoveTypeAbilities
	cp FIRE
	jp nz, .AfterMarvelScale
	call TwentyFivePercentBoost
	jp .AfterMarvelScale

.HeatProof:
	call CheckMoveTypeAbilities
	cp FIRE
	jp nz, .AfterMarvelScale
	call FiftyPercentNerf
	jp .AfterMarvelScale

.Multiscale:
	ld hl, wEnemyMonHP
	ldh a, [hBattleTurn]
	and a
	jr z, .CheckEnemyHP
	ld hl, wBattleMonHP
.CheckEnemyHP
	call DoCheckFullHPAbilities
	jp nz, .AfterMarvelScale
	call FiftyPercentNerf
	jp .AfterMarvelScale

.IronFist:
	ld a, BATTLE_VARS_MOVE_ANIM
	call GetBattleVar
	ld hl, PunchingMoves
	call CheckMoveInListAbilities
	ret nc
	jp TwentyPercentBoost

.SandForce:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_SANDSTORM
	ret nz
	call CheckMoveTypeAbilities
	cp ROCK
	jr z, .SandForceBoost
	cp GROUND
	jr z, .SandForceBoost
	cp STEEL
	ret nz
.SandForceBoost:
	jp ThirtyPercentBoost

.SheerForce:
	farcall SheerForceEffectCheck
	ret nc
	jp ThirtyPercentBoost

.Hustle:
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp SPECIAL
	ret nc
	jp FiftyPercentBoost

.Berserk:
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp SPECIAL
	ret c
	farcall GetHalfMaxHP
	call CheckUserHasEnoughHPAbilities
	ret c
	jp FiftyPercentBoost

.Reckless:
	ld a, BATTLE_VARS_MOVE_EFFECT
	call GetBattleVar
	cp EFFECT_RECOIL_HIT
	jp z, TwentyPercentBoost
	cp EFFECT_FLARE_BLITZ
	jp z, TwentyPercentBoost
	cp EFFECT_JUMP_KICK
	jp z, TwentyPercentBoost
	cp EFFECT_VOLT_TACKLE
	jp z, TwentyPercentBoost
	jp .NoBoostingAbilities

.Overgrow:
	call CheckMoveTypeAbilities
	cp GRASS
	jr z, .PinchHPCheck
	ret

.FlashFire:
	call CheckMoveTypeAbilities
	cp FIRE
	jp z, FiftyPercentBoost
	jp .NoBoostingAbilities

.Blaze:
	call CheckMoveTypeAbilities
	cp FIRE
	jr z, .PinchHPCheck
	ret
.Torrent:
	call CheckMoveTypeAbilities
	cp WATER
	jr z, .PinchHPCheck
	ret

.Swarm:
	call CheckMoveTypeAbilities
	cp BUG
	jr z, .PinchHPCheck
	ret

.PinchHPCheck:
	farcall GetThirdMaxHP
	call CheckUserHasEnoughHPAbilities
	ret c
	jp FiftyPercentBoost

.HugePower:
	jp HundredPercentBoost

.Galvanize:
	ld b, ELECTRIC
	jr .FinishTypeChange
.Pixilate:
	ld b, FAIRY
	jr .FinishTypeChange
.Refrigerate:
	ld b, ICE
	jr .FinishTypeChange
.FinishTypeChange:
	ld a, BATTLE_VARS_MOVE_POWER
	call GetBattleVar
	or a
	ret z
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVarAddr
	and TYPE_MASK
	and a
	ret nz
; Keep the category bits, contact checks rely on them
	ld a, [hl]
	or b
	ld [hl], a
	jp TwentyPercentBoost

.Technician:
	ld a, BATTLE_VARS_MOVE_POWER
	call GetBattleVar
	cp 60
	jr z, .TechnicianBoost
	jr c, .TechnicianBoost
	ret

.TechnicianBoost:
	jp FiftyPercentBoost

.Rivalry:
	farcall CheckOppositeGender
	ret c
	jr z, TwentyFivePercentBoost
	jp TwentyFivePercentNerf

.Analytic:
	call CheckOpponentWentFirstAbilities
	jr nz, ThirtyPercentBoost
	ret

.Transistor:
	call CheckMoveTypeAbilities
	cp ELECTRIC
	jr z, ThirtyPercentBoost
	ret

.SteelySpirit:
	call CheckMoveTypeAbilities
	cp STEEL
	jr z, FiftyPercentBoost
	ret

.SolarPower:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_SUN
	ret nz
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp PHYSICAL
	ret nc
	jp FiftyPercentBoost

.DragonsMaw:
	call CheckMoveTypeAbilities
	cp DRAGON
	jr z, FiftyPercentBoost
.NoBoostingAbilities:
	ret

TwentyFivePercentBoost:
	ld a, 25
	jr FinishBoost
HundredPercentBoost:
	ld a, 100
	jr FinishBoost
ThirtyPercentBoost:
	ld a, 30
	jr FinishBoost
TwentyPercentBoost:
	ld a, 20
	jr FinishBoost
FiftyPercentBoost:
	ld a, 50
FinishBoost:
	add 100
	ldh [hMultiplier], a
	call Multiply

	ld a, 100
	ldh [hDivisor], a
	ld b, 4
	call Divide
	ret

TwentyFivePercentNerf:
	ld a, 75
	ldh [hMultiplier], a
	call Multiply

	ld a, 100
	ldh [hDivisor], a
	ld b, 4
	jp Divide

FiftyPercentNerf:
	ld a, 50
	ldh [hMultiplier], a
	call Multiply

	ld a, 100
	ldh [hDivisor], a
	ld b, 4
	jp Divide

EffectiveDefensiveAbilities:
	call CheckNeutralGas
	ret z
	call GetUserAbility
	cp TINTED_LENS
	jr z, .TintedLens
.ReturnToDefensiveAbilities:
	call GetUserAbility
	cp MOLD_BREAKER
	ret z
	call GetTargetAbility
	cp SOLID_ROCK
	jr z, .SolidRock
	cp FILTER
	jr z, .SolidRock
	cp FUR_COAT
	jr z, .FurCoat
	ret

.TintedLens:
	ld a, [wTypeModifier]
	and $7f
	cp 5
	jr nz, .ReturnToDefensiveAbilities
	jp HundredPercentBoost

.SolidRock:
	ld a, [wTypeModifier]
	and $7f
	cp 20
	ret nz
	jp TwentyFivePercentNerf

.FurCoat:
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp SPECIAL
	ret nc
	jp FiftyPercentNerf

SharpnessMoves:
	dw CROSS_POISON
	dw CUT
	dw RAZOR_LEAF
	dw SLASH
	dw LEAF_BLADE
	dw STEEL_SLICE
	dw X_SCISSOR
	dw SOLAR_BLADE
	dw SHADOW_CLAW
	dw SACRED_SWORD
	dw STONE_AXE
	dw -1

MegaLauncherMoves:
	dw AURA_SPHERE
	dw DARK_PULSE
	dw DRAGON_PULSE
	dw WATER_PULSE
	dw -1

StrongJawMoves:
	dw BITE
	dw CRUNCH
	dw FIRE_FANG
	dw HYPER_FANG
	dw ICE_FANG
	dw POISON_FANG
	dw THUNDER_FANG
	dw -1

INCLUDE "data/moves/punching_moves.asm"

CheckMoveInListAbilities:
	; checks if the move ID in a belongs to a list of moves in hl
	push bc
	push de
	push hl
	call GetMoveIndexFromID
	ld b, h
	ld c, l
	pop hl
	ld de, 2
	call IsInHalfwordArray
	pop de
	pop bc
	ret

HustleCheck:
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	cp SPECIAL
	ret nc
	cp STATUS
	ret nc
	ret

CalcBothBattleStats::
; Recalculate both sides' stats. Preserves the turn.
; CalcPlayerStats and CalcEnemyStats need the turn of the side they calculate,
; but MachoBraceEffectOnSpeed affects the opponent of whoever's turn it is.
	ldh a, [hBattleTurn]
	push af
	call SetPlayerTurn
	farcall CalcPlayerStats
	call SetEnemyTurn
	farcall MachoBraceEffectOnSpeed
	farcall CalcEnemyStats
	call SetPlayerTurn
	farcall MachoBraceEffectOnSpeed
	pop af
	ldh [hBattleTurn], a
	ret

ApplySpeedAbilities::
	call CheckNeutralGas
	ret z
	ldh a, [hBattleTurn]
	and a
	jr z, .EnemySpeedAbilities
	ld a, [wPlayerAbility]
	jr .ConveneSpeedAbility
.EnemySpeedAbilities
	ld a, [wEnemyAbility]
.ConveneSpeedAbility
	ld de, 3
	ld hl, .SpeedAbilities
	call IsInArray
	jp nc, .NoSpeedAbility
	inc hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

.SpeedAbilities:
	dbw QUICK_FEET,   .QuickFeet
	dbw SWIFT_SWIM,   .SwiftSwim
	dbw CHLOROPHYLL,  .Chlorophyll
	dbw SAND_RUSH,    .SandRush
	dbw UNBURDEN,     .Unburden
	dbw SLUSH_RUSH,   .SlushRush
	db -1

.SwiftSwim:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_RAIN
	ret nz
	jp DoubleUserSpeed

.Chlorophyll:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_SUN
	ret nz
	jp DoubleUserSpeed

.SandRush:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_SANDSTORM
	ret nz
	jp DoubleUserSpeed

.SlushRush:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_HAIL
	ret nz
	jp DoubleUserSpeed

.Unburden:
	ld a, BATTLE_VARS_SUBSTATUS1_OPP
	call GetBattleVarAddr
	bit SUBSTATUS_UNBURDEN, [hl]
	ret z
	jp DoubleUserSpeed

.QuickFeet:
	ldh a, [hBattleTurn]
	and a
	jr z, .enemy
	ld a, [wBattleMonStatus]
	and 1 << PSN | 1 << BRN | 1 << PAR
	ret z
	jr FiftyPercentSpeedBoost

.enemy:
	ld a, [wEnemyMonStatus]
	and 1 << PSN | 1 << BRN | 1 << PAR
	ret z
	jr FiftyPercentSpeedBoost

.NoSpeedAbility:
	ret

FiftyPercentSpeedBoost:
	ldh a, [hBattleTurn]
	and a
	jr z, .enemy
; load wBattleMonSpeed into hMultiplicand
	ld hl, wBattleMonSpeed
	xor a
	ldh [hMultiplicand + 0], a
	ld a, [hli]
	ldh [hMultiplicand + 1], a
	ld a, [hl]
	ldh [hMultiplicand + 2], a
; Multiply by 150
	ld a, 50
	add 100
	ldh [hMultiplier], a
	call Multiply
; Divide by 100
	ld a, 100
	ldh [hDivisor], a
	ld b, 4
	call Divide
; load hQuotient back into wBattleMonSpeed
	ldh a, [hQuotient + 2]
	ld hl, wBattleMonSpeed
	ld [hli], a
	ldh a, [hQuotient + 3]
	ld [hl], a
	ret

.enemy
; load wEnemyMonSpeed into hMultiplicand
	ld hl, wEnemyMonSpeed
	xor a
	ldh [hMultiplicand + 0], a
	ld a, [hli]
	ldh [hMultiplicand + 1], a
	ld a, [hl]
	ldh [hMultiplicand + 2], a
; Multiply by 150
	ld a, 50
	add 100
	ldh [hMultiplier], a
	call Multiply
; Divide by 100
	ld a, 100
	ldh [hDivisor], a
	ld b, 4
	call Divide
; load hQuotient back into wEnemyMonSpeed
	ldh a, [hQuotient + 2]
	ld hl, wEnemyMonSpeed
	ld [hli], a
	ldh a, [hQuotient + 3]
	ld [hl], a
	ret

DoubleUserSpeed:
	ldh a, [hBattleTurn]
	and a
	jr z, .EnemySpeed
; load wBattleMonSpeed into hMultiplicand
	ld hl, wBattleMonSpeed
	xor a
	ldh [hMultiplicand + 0], a
	ld a, [hli]
	ldh [hMultiplicand + 1], a
	ld a, [hl]
	ldh [hMultiplicand + 2], a
; Multiply by 200
	ld a, 100
	add 100
	ldh [hMultiplier], a
	call Multiply
; Divide by 100
	ld a, 100
	ldh [hDivisor], a
	ld b, 4
	call Divide
; load hQuotient back into wBattleMonSpeed
	ldh a, [hQuotient + 2]
	ld hl, wBattleMonSpeed
	ld [hli], a
	ldh a, [hQuotient + 3]
	ld [hl], a
	ret

.EnemySpeed:
; load wEnemyMonSpeed into hMultiplicand
	ld hl, wEnemyMonSpeed
	xor a
	ldh [hMultiplicand + 0], a
	ld a, [hli]
	ldh [hMultiplicand + 1], a
	ld a, [hl]
	ldh [hMultiplicand + 2], a
; Multiply by 200
	ld a, 100
	add 100
	ldh [hMultiplier], a
	call Multiply
; Divide by 100
	ld a, 100
	ldh [hDivisor], a
	ld b, 4
	call Divide
; load hQuotient back into wEnemyMonSpeed
	ldh a, [hQuotient + 2]
	ld hl, wEnemyMonSpeed
	ld [hli], a
	ldh a, [hQuotient + 3]
	ld [hl], a
	ret

BattleCommand_SwitchTurnAbilities:
; switchturn

	ldh a, [hBattleTurn]
	xor 1
	ldh [hBattleTurn], a
	ret

CheckDefensiveAbilities:
	call CheckUserNeutralGasMoldBreaker
	ret z
	ld a, [wAttackMissed]
	and a
	ret nz
	call GetTargetAbility
	ld de, 3
	ld hl, .DefensiveAbilities
	call IsInArray
	jp nc, .NoDefensiveAbilities
	inc hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

.DefensiveAbilities:
	dbw FLASH_FIRE,      .FlashFire
	dbw WATER_ABSORB,    .WaterAbsorb
	dbw LEVITATE,        .Levitate
	dbw VOLT_ABSORB,     .VoltAbsorb
	dbw DRY_SKIN,        .DrySkin
	dbw SOUNDPROOF,      .Soundproof
	dbw MOTOR_DRIVE,     .MotorDrive
	dbw LIGHTNINGROD,    .Lightningrod
	dbw SAP_SIPPER,      .SapSipper
	dbw BULLETPROOF,     .Bulletproof
	dbw MAGMA_ARMOR,     .MagmaArmor
	db -1

.Levitate:
	call CheckMoveTypeAbilities
	cp GROUND
	ret nz
	call AnimateOppAbility
	ld hl, LevitateText
	call StdBattleTextbox
	jp EndMoveEffectAbilities

.FlashFire:
	call CheckMoveTypeAbilities
	cp FIRE
	ret nz
	ldh a, [hBattleTurn]
	and a
	jr z, .EnemyFlashFire
	ld a, 1
	ld [wPlayerFlashFire], a
	jr .FinishFlashFire

.EnemyFlashFire:
	ld a, 1
	ld [wEnemyFlashFire], a
.FinishFlashFire
	call MoveDelayAbility
	call GetTargetAbility
	ld hl, FlashFireText2
	call StdBattleTextbox
	jp EndMoveEffectAbilities

.SapSipper:
	call CheckMoveTypeAbilities
	cp GRASS
	ret nz
	call AnimateOppAbility
	farcall BattleCommand_SwitchTurn
	farcall BattleCommand_AttackUp
	farcall BattleCommand_SwitchTurn
	ld a, [wAttackMissed]
	and a
	ret nz
	call MoveDelayAbility
	call GetTargetAbility
	call Ability_LoadAbilityName
	ld a, b
	and a
	ld hl, FlashFireText
	call StdBattleTextbox
	jp EndMoveEffectAbilities

.Lightningrod:
	call CheckMoveTypeAbilities
	cp ELECTRIC
	ret nz
	call AnimateOppAbility
	farcall BattleCommand_SwitchTurn
	farcall BattleCommand_SpecialAttackUp
	farcall BattleCommand_SwitchTurn
	ld a, [wAttackMissed]
	and a
	ret nz
	call MoveDelayAbility
	ld hl, LightningRodText
	call StdBattleTextbox
	jp EndMoveEffectAbilities

.MotorDrive:
	call CheckMoveTypeAbilities
	cp ELECTRIC
	ret nz
	call AnimateOppAbility
	farcall BattleCommand_SwitchTurn
	farcall BattleCommand_SpeedUp
	farcall BattleCommand_SwitchTurn
	ld a, [wAttackMissed]
	and a
	ret nz
	call MoveDelayAbility
	ld hl, MotorDriveText
	call StdBattleTextbox
	jp EndMoveEffectAbilities

.Soundproof:
	call GetUserCurrentMove
	ld hl, SoundMoves
	call CheckMoveInListAbilities
	ret nc
	call PreventAbilityText
	jp EndMoveEffectAbilities

.Bulletproof:
	call GetUserCurrentMove
	ld hl, BulletproofMoves
	call CheckMoveInListAbilities
	ret nc
	call PreventAbilityText
	jp EndMoveEffectAbilities

.MagmaArmor:
	call CheckMoveTypeAbilities
	cp WATER
	ret nz
	call PreventAbilityText
	jr EndMoveEffectAbilities

.DrySkin:
	call CheckMoveTypeAbilities
	cp WATER
	ret nz
	jr CheckFullHPDefenseAbilities

.WaterAbsorb:
	call CheckMoveTypeAbilities
	cp WATER
	ret nz
	jr CheckFullHPDefenseAbilities

.VoltAbsorb:
	call CheckMoveTypeAbilities
	cp ELECTRIC
	ret nz
	jr CheckFullHPDefenseAbilities
.NoDefensiveAbilities
	ret

EndMoveEffectAbilities:
	farcall EndMoveEffect
	ret

GetUserCurrentMove:
	ldh a, [hBattleTurn]
	and a
	jr z, .PlayerCurrentMove
	ld a, [wCurEnemyMove]
	ret

.PlayerCurrentMove
	ld a, [wCurPlayerMove]
	ret

CheckFullHPDefenseAbilities:
	call AnimateOppAbility
	ld hl, wEnemyMonHP
	ldh a, [hBattleTurn]
	and a
	jr z, .got_hp
	ld hl, wBattleMonHP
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
	jr z, .NoRestore

.restore
	farcall GetQuarterMaxHP
	farcall RestoreHP
.NoRestore
	call MoveDelayAbility
	call GetTargetAbility
	call Ability_LoadAbilityName
	ld a, b
	and a
	ld hl, WaterAbsorbText
	call StdBattleTextbox
	jr EndMoveEffectAbilities

HandleEndMoveAbility::
	ld de, wBattleMonSpeed
	ld hl, wEnemyMonSpeed
	ld c, 2
	call CompareBytes
	jr z, .speed_tie
	jr nc, .player_goes_first
.enemy_goes_first
	ld a, [wEnemySwitched]
	and a
	jr nz, .SkipEnemy
	call ResetAllMisses
	call SetEnemyTurn
	call .do_it
.SkipEnemy
	ld a, [wPlayerSwitched]
	and a
	jr nz, .ResetSwitch
	call ResetAllMisses
	call SetPlayerTurn
	call .do_it

.ResetSwitch
	xor a
	ld [wEnemySwitched], a
	ld [wPlayerSwitched], a
	ret

.speed_tie
	call BattleRandom
	cp 50 percent + 1
	jr c, .player_goes_first
	jr .enemy_goes_first

.player_goes_first
	ld a, [wPlayerSwitched]
	and a
	jr nz, .SkipPlayer
	call ResetAllMisses
	call SetPlayerTurn
	call .do_it
.SkipPlayer
	ld a, [wEnemySwitched]
	and a
	jr nz, .ResetSwitch
	call ResetAllMisses
	call SetEnemyTurn
	call .do_it
	jr .ResetSwitch

.do_it
	call CheckNeutralGas
	ret z
	call GetUserAbility
	ld de, 3
	ld hl, .EndTurnAbilities
	call IsInArray
	jp nc, .NoEndTurnAbilities
	inc hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

.EndTurnAbilities:
	dbw RAIN_DISH,       .RainDish
	dbw DRY_SKIN,        .DrySkin
	dbw SPEED_BOOST,     .SpeedBoost
	dbw SHED_SKIN,       .ShedSkin
	dbw HYDRATION,       .Hydration
	dbw SOLAR_POWER,     .SolarPower
	dbw ICE_BODY,        .IceBody
	dbw MOODY,           .Moody
	db -1

.RainDish:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_RAIN
	ret nz
	jp CheckFullHPAbilities

.Hydration:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_RAIN
	ret nz
	call CheckStatusAbilities
	ret z
	call BattleRandom
	cp 30 percent + 1
	ret nc
	call AnimateUserAbility
	ld a, BATTLE_VARS_STATUS
	call GetBattleVarAddr
	xor a
	ld [hl], a
	ld hl, HydrationText
	jp StdBattleTextbox

.DrySkin:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_RAIN
	jr z, .DrySkinRain
	cp WEATHER_SUN
	ret nz
	call AnimateUserAbility
	farcall GetEighthMaxHP
	farcall SubtractHPFromUser
	ld hl, DrySkinHurtText
	call StdBattleTextbox
	jp CheckFaintAbilities

.DrySkinRain:
	jp CheckFullHPAbilities

.IceBody:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_HAIL
	ret nz
	jp CheckFullHPAbilities

.SpeedBoost:
	farcall BattleCommand_SpeedUp
	ld a, [wFailedMessage]
	and a
	ret nz
	call AnimateUserAbility
	farcall BattleCommand_StatUpMessage
	ret

.Moody:
	call BattleRandom
	cp 20 percent
	jr c, .Next1
	farcall BattleCommand_AttackUp2
	jr .MoodyStatUpText

.Next1
	call BattleRandom
	cp 25 percent
	jr c, .Next2
	farcall BattleCommand_DefenseUp2
	jr .MoodyStatUpText

.Next2
	call BattleRandom
	cp 33 percent
	jr c, .Next3
	farcall BattleCommand_SpeedUp2
	jr .MoodyStatUpText

.Next3
	call BattleRandom
	cp 50 percent
	jr c, .MoodySpDefUp
	farcall BattleCommand_SpecialAttackUp2
	jr .MoodyStatUpText
.MoodySpDefUp
	farcall BattleCommand_SpecialDefenseUp2
.MoodyStatUpText
	ld a, [wAttackMissed]
	and a
	jr nz, .MoodyDown
	call AnimateUserAbility
	farcall BattleCommand_StatUpMessage
	ld a, 1
	ld [wStatChangeHappened], a
.MoodyDown
	call BattleRandom
	cp 20 percent
	jr c, .Next4
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_AttackDown
	jr .MoodyStatDownText

.Next4
	call BattleRandom
	cp 25 percent
	jr c, .Next5
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_DefenseDown
	jr .MoodyStatDownText

.Next5
	call BattleRandom
	cp 33 percent
	jr c, .Next6
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_SpeedDown
	jr .MoodyStatDownText

.Next6
	call BattleRandom
	cp 50 percent
	jr c, .MoodySpDefDown
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_SpecialAttackDown
	jr .MoodyStatDownText
.MoodySpDefDown
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_SpecialDefenseDown
.MoodyStatDownText
	ld a, [wStatChangeHappened]
	and a
	jr nz, .SkipAnimation
	call AnimateUserAbility
.SkipAnimation
	xor a
	ld [wStatChangeHappened], a
	ld a, [wAttackMissed]
	and a
	jp nz, BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_StatDownMessage
	jp BattleCommand_SwitchTurnAbilities

.SolarPower:
	call CheckCloudNine
	ret z
	ld a, [wBattleWeather]
	cp WEATHER_SUN
	ret nz
	call AnimateUserAbility
	farcall GetEighthMaxHP
	farcall SubtractHPFromUser
	ld hl, SolarPowerText
	call StdBattleTextbox
	jp CheckFaintAbilities

.ShedSkin:
	call CheckStatusAbilities
	ret z
	call BattleRandom
	cp 30 percent + 1
	ret nc
	call AnimateUserAbility
	ld a, BATTLE_VARS_STATUS
	call GetBattleVarAddr
	xor a
	ld [hl], a
	ld hl, ShedSkinText
	call StdBattleTextbox
.NoEndTurnAbilities:
	ret

CheckStatusAbilities:
	ld a, BATTLE_VARS_STATUS
	call GetBattleVar
	and a
	ret

CheckFullHPAbilities:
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
	call AnimateUserAbility
	farcall GetEighthMaxHP
	farcall SwitchTurnCore
	farcall RestoreHP
	farcall SwitchTurnCore
	call MoveDelayAbility
	call GetUserAbility
	call Ability_LoadAbilityName
	ld a, b
	and a
	ld hl, WaterAbsorbText
	jp StdBattleTextbox

DoCheckFullHPAbilities:
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld c, a
	ld a, [hli]
	cp b
	ret nz
	ld a, [hl]
	cp c
	ret

BulletproofMoves:
	dw ACID_SPRAY
	dw AURA_SPHERE
	dw BARRAGE
	dw BULLET_SEED
	dw EGG_BOMB
	dw ENERGY_BALL
	dw FOCUS_BLAST
	dw GYRO_BALL
	dw MUD_BOMB
	dw OCTAZOOKA
	dw ROCK_BLAST
	dw ROCK_WRECKER
	dw SEED_BOMB
	dw SHADOW_BALL
	dw SLUDGE_BOMB
	dw ZAP_CANNON
	dw -1

PreventStatDrop::
	ld a, BATTLE_VARS_MOVE_EFFECT
	call GetBattleVar
	cp EFFECT_ATTACK_DOWN_HIT
	jr c, PreventAbilityText
	cp EFFECT_EVASION_DOWN_HIT + 1
	ret c
	cp EFFECT_ALL_DOWN_HIT
	jr c, PreventAbilityText
	cp EFFECT_SP_DEF_DOWN_2_HIT + 1
	ret c

PreventAbilityText::
	call AnimateOppAbility
	call GetTargetAbility
	call Ability_LoadAbilityName
	ld a, b
	and a
	ld hl, SoundproofText
	jp StdBattleTextbox

EnemySwitchAbilities:
	call CheckNeutralGas
	ret z
	ld a, [wEnemyAbility]
	cp REGENERATOR
	jr z, .EnemyRegeneratorAbility
	cp NATURAL_CURE
	ret nz
	xor a
	ld [wEnemyMonStatus], a
	jp UpdateEnemyMonInParty

.EnemyRegeneratorAbility
	ld hl, wEnemyMonMaxHP
	call GetThirdMaxHPAbilities
	call BattleCommand_SwitchTurnAbilities
	ld hl, wEnemyMonMaxHP
	call RestoreHPAbilities
	call BattleCommand_SwitchTurnAbilities
	jp UpdateEnemyMonInParty

PlayerSwitchAbilities:
	ld a, [wBattleHasJustStarted]
	and a
	ret nz
	call CheckNeutralGas
	ret z
	ld a, [wPlayerAbility]
	cp REGENERATOR
	jr z, .PlayerRegeneratorAbility
	cp NATURAL_CURE
	ret nz
;	ld a, BATTLE_VARS_STATUS
;	call GetBattleVarAddr
;	and a
;	ret nz
;	ld a, BATTLE_VARS_STATUS
;	call GetBattleVarAddr
;	xor a
;	ld [hl], a
;	ret
	ld a, [wLastPlayerMon]
	call UpdateBattleMon
	xor a
	ld [wBattleMonStatus], a
	call UpdateBattleMonInParty
	jp UpdateUserInParty

.PlayerRegeneratorAbility
	call SetPlayerTurn
	ld a, [wLastPlayerMon]
	call UpdateBattleMon
	ld hl, wBattleMonMaxHP
	call DoCheckFullHPAbilities
	ret z
	ld a, [wLastPlayerMon]
	call UpdateBattleMon
	call GetThirdMaxHPAbilities
;	call BattleCommand_SwitchTurnAbilities
	ld hl, wBattleMonMaxHP
	call RestoreHPAbilities
;	call BattleCommand_SwitchTurnAbilities
	jp UpdateBattleMonInParty

GetMaxHPAbilities:
.ok
	ld a, [hli]
	ld [wBuffer2], a
	ld b, a

	ld a, [hl]
	ld [wBuffer1], a
	ld c, a
	ret

GetThirdMaxHPAbilities:
; Assumes HP<768
	call GetMaxHPAbilities
	xor a
	inc b
.loop
	dec b
	inc a
	dec bc
	dec bc
	dec bc
	inc b
	jr nz, .loop
	dec a
	ld c, a
	ret nz
	inc c ; At least 1
	ret

RestoreHPAbilities:
	ld a, [hli]
	ld [wBuffer2], a
	ld a, [hld]
	ld [wBuffer1], a
	dec hl
	ld a, [hl]
	ld [wBuffer3], a
	add c
	ld [hld], a
	ld [wBuffer5], a
	ld a, [hl]
	ld [wBuffer4], a
	adc b
	ld [hli], a
	ld [wBuffer6], a

	ld a, [wBuffer1]
	ld c, a
	ld a, [hld]
	sub c
	ld a, [wBuffer2]
	ld b, a
	ld a, [hl]
	sbc b
	jr c, .asm_3cd2d
	ld a, b
	ld [hli], a
	ld [wBuffer6], a
	ld a, c
	ld [hl], a
	ld [wBuffer5], a
.asm_3cd2d
	ret

SynchronizeCheck:
	ld a, BATTLE_VARS_STATUS
	call GetBattleVarAddr
	and a
	ret nz
	call GetTargetAbility
	cp SYNCHRONIZE
	ret

CheckPoisonSynchronize:
	call GetUserAbility
	cp IMMUNITY
	ret z
	ld b, POISON
	call CheckIfUserIsGivenTypeAbility
	ret z
	ld b, STEEL
	jp CheckIfUserIsGivenTypeAbility

SynchronizePoisonCheck:
	call SynchronizeCheck
	ret nz
	call CheckPoisonSynchronize
	ret z
	call AnimateOppAbility
	ld hl, SynchronizeText
	call StdBattleTextbox
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_PoisonTarget
	jp BattleCommand_SwitchTurnAbilities

SynchronizeToxicCheck:
	call SynchronizeCheck
	ret nz
	call CheckPoisonSynchronize
	ret z
	call AnimateOppAbility
	ld hl, SynchronizeText
	call StdBattleTextbox
	ld a, BATTLE_VARS_SUBSTATUS5
	call GetBattleVarAddr
	ldh a, [hBattleTurn]
	and a
	ld de, wPlayerToxicCount
	jr z, .ok
	ld de, wEnemyToxicCount
.ok
	set SUBSTATUS_TOXIC, [hl]
	xor a
	ld [de], a
	farcall BattleCommand_SwitchTurnAbilities
	farcall PoisonOpponent
	farcall BattleCommand_SwitchTurnAbilities
	ret

SynchronizeBurnCheck:
	call SynchronizeCheck
	ret nz
	call CheckNeutralGas
	ret z
	call GetUserAbility
	cp WATER_VEIL
	ret z
	ld b, FIRE
	call CheckIfUserIsGivenTypeAbility
	ret z
	call AnimateOppAbility
	ld hl, SynchronizeText
	call StdBattleTextbox
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_BurnTarget
	jp BattleCommand_SwitchTurnAbilities

SynchronizeParalyzeCheck:
	call SynchronizeCheck
	ret nz
	call CheckNeutralGas
	ret z
	ld b, ELECTRIC
	call CheckIfUserIsGivenTypeAbility
	ret z
	call GetUserAbility
	cp LIMBER
	ret z
	call AnimateOppAbility
	ld hl, SynchronizeText
	call StdBattleTextbox
	call BattleCommand_SwitchTurnAbilities
	farcall BattleCommand_ParalyzeTarget
	jp BattleCommand_SwitchTurnAbilities

TransformCopyAbility::
	ldh a, [hBattleTurn]
	and a
	jr z, .PlayerAbility
	ld a, [wPlayerAbility]
	ld [wEnemyAbility], a
	ret

.PlayerAbility
	ld a, [wEnemyAbility]
	ld [wPlayerAbility], a
	ret

CheckUserHasEnoughHPAbilities:
	ld hl, wBattleMonHP + 1
	ldh a, [hBattleTurn]
	and a
	jr z, .ok
	ld hl, wEnemyMonHP + 1
.ok
	ld a, c
	sub [hl]
	dec hl
	ld a, b
	sbc [hl]
	ret

CheckOpponentWentFirstAbilities:
; Returns a=0, z if user went first
; Returns a=1, nz if opponent went first
	push bc
	ld a, [wEnemyGoesFirst] ; 0 if player went first
	ld b, a
	ldh a, [hBattleTurn] ; 0 if it's the player's turn
	xor b ; 1 if opponent went first
	pop bc
	ret

EnemyAlchemyPower:
	ld a, [wEnemyAbility]
	cp ALCHEMY_POWER
	ret nz
	ld a, [wPlayerAbility]
	cp NEUTRAL_GAS
	ret z
	cp TRACE
	ret z
	cp IMPOSTER
	ret z
	call MoveDelayAbility
	ld a, [wPlayerAbility]
	ld [wEnemyAbility], a
	call Ability_LoadAbilityName
	ld a, b
	and a
	ld hl, EnemyTraceText
	jp StdBattleTextbox

UserAlchemyPower:
	ld a, [wPlayerAbility]
	cp ALCHEMY_POWER
	ret nz
	ld a, [wEnemyAbility]
	cp NEUTRAL_GAS
	ret z
	cp TRACE
	ret z
	cp IMPOSTER
	ret z
	call MoveDelayAbility
	ld a, [wEnemyAbility]
	ld [wPlayerAbility], a
	call Ability_LoadAbilityName
	ld a, b
	and a
	ld hl, PlayerTraceText
	jp StdBattleTextbox

UsePinchBerry:
	call CheckNeutralGas
	jr z, .SkipGluttony
	call GetTargetAbility
	cp UNNERVE
	ret z
	call GetUserAbility
	cp GLUTTONY
	jr nz, .SkipGluttony
	farcall GetHalfMaxHP
	jr .FinishGluttony
.SkipGluttony
	farcall GetQuarterMaxHP
.FinishGluttony
	call CheckUserHasEnoughHPAbilities
	ret c
	call GetUserAbility
	cp CONTRARY
	jp z, ContraryPinchBerries
	callfar GetUserItem
	ld a, b
	cp HELD_ATTACK_UP
	jr z, .LiechiBerry
	cp HELD_DEFENSE_UP
	jr z, .GanlonBerry
	cp HELD_SPEED_UP
	jr z, .SalacBerry
	cp HELD_SP_ATTACK_UP
	jr z, .PetayaBerry
	cp HELD_SP_DEFENSE_UP
	ret nz
	call PinchBerryAnimation
	farcall BattleCommand_SpecialDefenseUp
	jp PinchBerryStatUp
.SalacBerry
	call PinchBerryAnimation
	farcall BattleCommand_SpeedUp
	jp PinchBerryStatUp
.LiechiBerry
	call PinchBerryAnimation
	farcall BattleCommand_AttackUp
	jp PinchBerryStatUp
.GanlonBerry
	call PinchBerryAnimation
	farcall BattleCommand_DefenseUp
	jp PinchBerryStatUp
.PetayaBerry
	call PinchBerryAnimation
	farcall BattleCommand_SpecialAttackUp
PinchBerryStatUp:
	ld a, [wAttackMissed]
	and a
	jr nz, UserUnburden
	farcall BattleCommand_StatUpMessage
UserUnburden:
	call BattleCommand_SwitchTurnAbilities
	call UnburdenScript
	jp BattleCommand_SwitchTurnAbilities

UnburdenScript:
; Call after the opponent's held item is used up, like ConsumeHeldItem.
	call CheckNeutralGas
	ret z
	call GetTargetAbility
	cp UNBURDEN
	ret nz
	ld a, BATTLE_VARS_SUBSTATUS1_OPP
	call GetBattleVarAddr
	set SUBSTATUS_UNBURDEN, [hl]
	ld hl, UnburdenText
	call StdBattleTextbox
	jp CalcBothBattleStats

ContraryPinchBerries:
	callfar GetUserItem
	ld a, b
	cp HELD_ATTACK_UP
	jr z, .LiechiBerry
	cp HELD_DEFENSE_UP
	jr z, .GanlonBerry
	cp HELD_SPEED_UP
	jr z, .SalacBerry
	cp HELD_SP_ATTACK_UP
	jr z, .PetayaBerry
	cp HELD_SP_DEFENSE_UP
	ret nz
	call PinchBerryAnimation
	farcall BattleCommand_SpecialDefenseDown
	jp PinchBerryStatDown
.SalacBerry
	call PinchBerryAnimation
	farcall BattleCommand_SpeedDown
	jp PinchBerryStatDown
.LiechiBerry
	call PinchBerryAnimation
	farcall BattleCommand_AttackDown
	jp PinchBerryStatDown
.GanlonBerry
	call PinchBerryAnimation
	farcall BattleCommand_DefenseDown
	jp PinchBerryStatDown
.PetayaBerry
	call PinchBerryAnimation
	farcall BattleCommand_SpecialAttackDown
PinchBerryStatDown:
	ld a, [wAttackMissed]
	and a
	jp nz, UserUnburden
	farcall BattleCommand_StatDownMessage
	jp UserUnburden

PinchBerryAnimation:
	callfar GetUserItem
	ld a, [hl]
	ld [wNamedObjectIndexBuffer], a
	call GetItemName
	callfar BattleCommand_SwitchTurn
	callfar ItemRecoveryAnim
	callfar ConsumeHeldItem
	callfar BattleCommand_SwitchTurn
	ld hl, PinchBerryText
	jp StdBattleTextbox

Ability_LoadAbilitySlideIn:
;	ldh a, [hBattleTurn]
;	and a
;	jr z, .PlayerAbility
	jp AnimateUserAbility

CheckMoveTypeAbilities:
	ld a, BATTLE_VARS_MOVE_TYPE
	call GetBattleVar
	and TYPE_MASK
	ret

CheckSubstituteMove::
	xor a
	ld [wSubstituteMoves], a
	call CheckNeutralGas
	jr z, .skipinfiltrator
	call GetUserAbility
	cp INFILTRATOR
	jr z, .Yes
.skipinfiltrator
	ldh a, [hBattleTurn]
	and a
	jr z, .PlayerSubstituteMove
	ld a, [wCurEnemyMove]
	jr .FinishSubstituteMove

.PlayerSubstituteMove
	ld a, [wCurPlayerMove]
.FinishSubstituteMove
	ld hl, SubstituteMoves
	call CheckMoveInListAbilities
	ret nc
.Yes
	ld a, 1
	ld [wSubstituteMoves], a
	ret

INCLUDE "data/moves/substitute_moves.asm"

SafeguardAbilities:
	push hl
	ld hl, wEnemyScreens
	ldh a, [hBattleTurn]
	and a
	jr nz, .got_turn
	ld hl, wPlayerScreens

.got_turn
	bit SCREENS_SAFEGUARD, [hl]
	pop hl
	ret

CheckIfTargetIsGivenTypeAbility:
	ld de, wEnemyMonType1
	ldh a, [hBattleTurn]
	and a
	jr z, .ok
	ld de, wBattleMonType1
.ok
	ld a, [de]
	inc de
	cp b
	ret z
	ld a, [de]
	cp b
	ret

CheckIfUserIsGivenTypeAbility:
	ld de, wEnemyMonType1
	ldh a, [hBattleTurn]
	and a
	jr nz, .ok
	ld de, wBattleMonType1
.ok
	ld a, [de]
	inc de
	cp b
	ret z
	ld a, [de]
	cp b
	ret

CheckFaintTargetAbilities:
	ldh a, [hBattleTurn]
	and a
	jr z, EnemyFaintAbilities
	jr PlayerFaintAbilities

CheckFaintAbilities::
	ldh a, [hBattleTurn]
	and a
	jr z, PlayerFaintAbilities
EnemyFaintAbilities:
	ld hl, wEnemyMonHP
	call CheckIfHPIsZeroAbilities
	ret nz
;	farcall HandleEnemyMonFaint
	scf
	ret

CheckIfHPIsZeroAbilitiesFoe:
	ldh a, [hBattleTurn]
	and a
	jr z, .EnemyFaintAbilities
	ld hl, wBattleMonHP
	jp CheckIfHPIsZeroAbilities

.EnemyFaintAbilities
	ld hl, wEnemyMonHP
	jp CheckIfHPIsZeroAbilities

PlayerFaintAbilities:
	ld hl, wBattleMonHP
	call CheckIfHPIsZeroAbilities
	ret nz
;	farcall HandlePlayerMonFaint
	scf
	ret

CheckIfHPIsZeroAbilities:
	ld a, [hli]
	or [hl]
	ret

ResetAllMisses::
	xor a
	ld [wFailedMessage], a
	ld [wEffectFailed], a
	ld [wAttackMissed], a
	ret
