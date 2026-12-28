GetTrademonFrontpic:
	ld a, [wOTTrademonCaughtTime]
	ld [wBufferMonForm], a ; for GetBaseData
	ld a, [wOTTrademonSpecies]
	ld [wCurPartySpecies], a ; GetUnownLetter checks it
	ld [wCurSpecies], a
	ld hl, wOTTrademonDVs
	ld bc, wOTTrademonCaughtTime
	ld de, vTiles2
	push de
	predef GetUnownLetter
	call GetBaseData
	pop de
	predef GetAnimatedFrontpic
	ret

AnimateTrademonFrontpic:
	ld a, [wOTTrademonSpecies]
	call IsAPokemon
	ret c
	farcall ShowOTTrademonStats
	ld a, [wOTTrademonSpecies]
	ld [wCurPartySpecies], a
	ld a, [wOTTrademonDVs]
	ld [wTempMonDVs], a
	ld a, [wOTTrademonDVs + 1]
	ld [wTempMonDVs + 1], a
	ld a, [wOTTrademonCaughtTime]
	ld [wTempMonCaughtTime], a ; form and shininess for the palette
	ld b, SCGB_PLAYER_OR_MON_FRONTPIC_PALS
	call GetSGBLayout
	ld a, %11100100 ; 3,2,1,0
	call DmgToCgbBGPals
	farcall TradeAnim_ShowGetmonFrontpic
	ld a, [wOTTrademonSpecies]
	ld [wCurPartySpecies], a
	hlcoord 7, 2
	ld d, $0
	ld e, ANIM_MON_TRADE
	predef AnimateFrontpic
	ret
