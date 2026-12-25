Script_AbortBugContest:
	checkflag ENGINE_BUG_CONTEST_TIMER
	iffalse .finish
	setflag ENGINE_DAILY_BUG_CONTEST
	special ContestReturnMons
.finish
	end

FindItemInBallScript::
	callasm .TryReceiveItem
	iffalse .no_room
	pause 10
	callasm .CheckPlayerBike
	iftrue .DontSwitchSprite
	callasm .SetPlayerSprite
	readmem wBuffer2
	writevar VAR_MOVEMENT
	special ReplaceKrisSprite
	disappear LAST_TALKED
	opentext
	writetext .text_found
	callasm ShowItemIcon
	playsound SFX_ITEM
	pause 60
	itemnotify
	closetext
	callasm .RestorePlayerSprite
	pause 10
	end

.no_room
	opentext
	writetext .text_found
	waitbutton
	writetext .text_bag_full
	waitbutton
	closetext
	end

.text_found
	; found @ !
	text_far UnknownText_0x1c0a1c
	text_end

.text_bag_full
	; But   can't carry any more items.
	text_far UnknownText_0x1c0a2c
	text_end

.CheckPlayerBike
	ld a, [wPlayerState]
	cp PLAYER_BIKE
	ret z
	ld a, $0
	ld [wScriptVar], a
	ret

.DontSwitchSprite
	disappear LAST_TALKED
	opentext
	writetext .text_found
	callasm ShowItemIcon
	playsound SFX_ITEM
	pause 60
	itemnotify
	closetext
	pause 10
	end

.TryReceiveItem:
	xor a
	ld [wScriptVar], a
	ld a, [wItemBallItemID]
	ld [wNamedObjectIndexBuffer], a
	call GetItemName
	ld hl, wStringBuffer3
	call CopyName2
	ld de, wStringBuffer3 + STRLEN("TM##")
	farcall AppendTMHMMoveName
	ld a, [wItemBallItemID]
	ld [wCurItem], a
	ld a, [wItemBallQuantity]
	ld [wItemQuantityChangeBuffer], a
	ld hl, wNumItems
	call ReceiveItem
	ret nc
	ld a, $1
	ld [wScriptVar], a
	ret

.RestorePlayerSprite:
	push bc
	ld a, PLAYER_NORMAL
	ld [wPlayerState], a
	call ReplaceKrisSprite ; UpdateSprites
	pop bc
	ret

.SetPlayerSprite:
	ld a, PLAYER_ITEM
	ld [wBuffer2], a
	ret