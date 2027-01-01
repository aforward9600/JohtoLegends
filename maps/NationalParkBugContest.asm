	object_const_def ; object_event constants
	const NATIONALPARKBUGCONTEST_YOUNGSTER1
	const NATIONALPARKBUGCONTEST_YOUNGSTER2
	const NATIONALPARKBUGCONTEST_ROCKER
	const NATIONALPARKBUGCONTEST_POKEFAN_M
	const NATIONALPARKBUGCONTEST_YOUNGSTER3
	const NATIONALPARKBUGCONTEST_YOUNGSTER4
	const NATIONALPARKBUGCONTEST_LASS
	const NATIONALPARKBUGCONTEST_YOUNGSTER5
	const NATIONALPARKBUGCONTEST_YOUNGSTER6
	const NATIONALPARKBUGCONTEST_YOUNGSTER7
	const NATIONALPARKBUGCONTEST_POKE_BALL1
	const NATIONALPARKBUGCONTEST_POKE_BALL2
	const NATIONALPARKBUGCONTEST_ENGINEER

; The park's items, sign and engineer share National Park's scripts,
; so this map must stay in the same section as NationalPark.asm.

NationalParkBugContest_MapScripts:
	db 0 ; scene scripts

	db 0 ; callbacks

BugCatchingContestant1AScript:
	jumptextfaceplayer BugCatchingContestant1AText

BugCatchingContestant2AScript:
	jumptextfaceplayer BugCatchingContestant2AText

BugCatchingContestant3AScript:
	jumptextfaceplayer BugCatchingContestant3AText

BugCatchingContestant4AScript:
	jumptextfaceplayer BugCatchingContestant4AText

BugCatchingContestant5AScript:
	jumptextfaceplayer BugCatchingContestant5AText

BugCatchingContestant6AScript:
	jumptextfaceplayer BugCatchingContestant6AText

BugCatchingContestant7AScript:
	jumptextfaceplayer BugCatchingContestant7AText

BugCatchingContestant8AScript:
	jumptextfaceplayer BugCatchingContestant8AText

BugCatchingContestant9AScript:
	jumptextfaceplayer BugCatchingContestant9AText

BugCatchingContestant10AScript:
	jumptextfaceplayer BugCatchingContestant10AText

BugCatchingContestant1AText:
	text "Anton: I'm going"
	line "to win! Don't"
	cont "bother me."
	done

BugCatchingContestant2AText:
	text "Stevie: My Butter-"
	line "free puts #mon"
	cont "to sleep with sle-"
	cont "ep Powder."
	done

BugCatchingContestant3AText:
	text "Fabio: I'm raising"
	line "fast #mon for"
	cont "battles."
	done

BugCatchingContestant4AText:
	text "Bernard: I'm not"
	line "concerned about"
	cont "winning."

	para "I'm just looking"
	line "for rare #mon."
	done

BugCatchingContestant5AText:
	text "Elmer: Ssh! You'w"
	line "scare off Scyther."

	para "I'w tawk to you"
	line "waiter."
	done

BugCatchingContestant6AText:
	text "Garret: You should"
	line "weaken bug #mon"

	para "first, then throw"
	line "a Ball."
	done

BugCatchingContestant7AText:
	text "Haylee: I love bug"
	line "#mon."

	para "I guess you must"
	line "like them too."
	done

BugCatchingContestant8AText:
	text "Buzzy: I've been"
	line "collecting bug"

	para "#mon since I"
	line "was just a baby."

	para "There's no way I'm"
	line "going to lose!"
	done

BugCatchingContestant9AText:
	text "Timmy: If you've"
	line "got the time to"

	para "chat, go find some"
	line "bug #mon."
	done

BugCatchingContestant10AText:
	text "Pierce: I've stud-"
	line "ied about bug"
	cont "#mon a lot."

	para "I'm going to win"
	line "for sure."
	done

NationalParkBugContest_MapEvents:
	db 4 ; warp events
	warp_event 33, 18, ROUTE_36_NATIONAL_PARK_GATE, 1
	warp_event 33, 19, ROUTE_36_NATIONAL_PARK_GATE, 2
	warp_event 10, 47, ROUTE_35_NATIONAL_PARK_GATE, 1
	warp_event 11, 47, ROUTE_35_NATIONAL_PARK_GATE, 2

	db 0 ; coord events

	db 2 ; bg events
	bg_event 33, 16, BGEVENT_READ, NationalParkRelaxationSquareSign
	bg_event  2, 34, BGEVENT_ITEM, NationalParkHiddenFullHeal

	db 13 ; object events
	object_event 16, 24, SPRITE_BUG_CATCHER, SPRITEMOVEDATA_WANDER, 2, 2, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, BugCatchingContestant1AScript, EVENT_BUG_CATCHING_CONTESTANT_1A
	object_event 33, 29, SPRITE_BUG_CATCHER, SPRITEMOVEDATA_WANDER, 2, 2, -1, -1, PAL_NPC_GREEN, OBJECTTYPE_SCRIPT, 0, BugCatchingContestant2AScript, EVENT_BUG_CATCHING_CONTESTANT_2A
	object_event  7, 19, SPRITE_ROCKER, SPRITEMOVEDATA_STANDING_UP, 0, 0, -1, -1, PAL_NPC_BLUE, OBJECTTYPE_SCRIPT, 0, BugCatchingContestant3AScript, EVENT_BUG_CATCHING_CONTESTANT_3A
	object_event  7,  7, SPRITE_POKEFAN_M, SPRITEMOVEDATA_WALK_UP_DOWN, 1, 0, -1, -1, PAL_NPC_BROWN, OBJECTTYPE_SCRIPT, 0, BugCatchingContestant4AScript, EVENT_BUG_CATCHING_CONTESTANT_4A
	object_event 19,  7, SPRITE_BUG_CATCHER, SPRITEMOVEDATA_SPINRANDOM_SLOW, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, BugCatchingContestant5AScript, EVENT_BUG_CATCHING_CONTESTANT_5A
	object_event 36, 11, SPRITE_YOUNGSTER, SPRITEMOVEDATA_WANDER, 3, 3, -1, -1, PAL_NPC_GREEN, OBJECTTYPE_SCRIPT, 0, BugCatchingContestant6AScript, EVENT_BUG_CATCHING_CONTESTANT_6A
	object_event 28,  8, SPRITE_LASS, SPRITEMOVEDATA_WALK_LEFT_RIGHT, 2, 0, -1, -1, PAL_NPC_BLUE, OBJECTTYPE_SCRIPT, 0, BugCatchingContestant7AScript, EVENT_BUG_CATCHING_CONTESTANT_7A
	object_event  2, 39, SPRITE_BUG_CATCHER, SPRITEMOVEDATA_WANDER, 1, 1, -1, -1, PAL_NPC_BROWN, OBJECTTYPE_SCRIPT, 0, BugCatchingContestant8AScript, EVENT_BUG_CATCHING_CONTESTANT_8A
	object_event 36, 32, SPRITE_YOUNGSTER, SPRITEMOVEDATA_WANDER, 1, 1, -1, -1, PAL_NPC_GREEN, OBJECTTYPE_SCRIPT, 0, BugCatchingContestant9AScript, EVENT_BUG_CATCHING_CONTESTANT_9A
	object_event 36, 44, SPRITE_YOUNGSTER, SPRITEMOVEDATA_WANDER, 3, 3, -1, -1, PAL_NPC_BLUE, OBJECTTYPE_SCRIPT, 0, BugCatchingContestant10AScript, EVENT_BUG_CATCHING_CONTESTANT_10A
	object_event 24, 51, SPRITE_POKE_BALL, SPRITEMOVEDATA_STILL, 0, 0, -1, -1, 0, OBJECTTYPE_ITEMBALL, 0, NationalParkEther, EVENT_NATIONAL_PARK_ETHER
	object_event  5, 50, SPRITE_POKE_BALL, SPRITEMOVEDATA_STILL, 0, 0, -1, -1, PAL_NPC_BLUE, OBJECTTYPE_ITEMBALL, 0, NationalParkTMDig, EVENT_NATIONAL_PARK_TM_SLEEP_TALK
	object_event 29, 18, SPRITE_ENGINEER, SPRITEMOVEDATA_STANDING_RIGHT, 0, 0, -1, -1, 0, OBJECTTYPE_SCRIPT, 0, NationalParkEngineerScript, -1
