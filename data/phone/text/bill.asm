BillPhoneMornGreetingText:
	text "Good morning!"

	para "This is the #-"
	line "mon Storage System"

	para "Administration"
	line "Service."
	done

BillPhoneDayGreetingText:
	text "Good day!"

	para "This is the #-"
	line "mon Storage System"

	para "Administration"
	line "Service."
	done

BillPhoneNiteGreetingText:
	text "Good evening!"

	para "This is the #-"
	line "mon Storage System"

	para "Administration"
	line "Service."
	done

BillPhoneGenericText:
	text "Who's calling?"

	para "<PLAY_G>, is it?"
	line "Hang on a sec…"

	para "<……>"
	line "<……>"
	done

BillPhonePlentyOfRoomText:
	text "Thanks for"
	line "waiting!"

	para "<PLAY_G>, the PC"
	line "has room for over"
	cont "250 more #mon."

	para "Get out there and"
	line "fill it up!"
	done

BillPhoneNotFullText:
	text "Thanks for"
	line "waiting!"

	para "<PLAY_G>, the PC"
	line "has room for @"
	text_ram wStringBuffer3
	text_start
	cont "more #mon."

	para "Get out there and"
	line "fill it up!"
	done

BillPhoneNearlyFullText:
	text "Thanks for"
	line "waiting!"

	para "<PLAY_G>, the PC"
	line "has room for only"
	cont "@"
	text_ram wStringBuffer3
	text " more #mon."

	para "Maybe you should"
	line "let some go."
	done

BillPhoneFullText:
	text "Thanks for"
	line "waiting!"

	para "<PLAY_G>, the PC"
	line "is full!"

	para "You'll have to let"
	line "some #mon go if"

	para "you want to catch"
	line "more #mon."
	done

BillPhoneNewlyFullText:
	text "An Abra teleported"
	line "to you, holding a"
	cont "note."

	para "To <PLAYER>:"

	para "Thank you for us-"
	line "ing the Abra Deli-"
	cont "very System!"

	para "That last #mon"
	line "you sent filled"
	cont "the PC up."

	para "You'll have to let"
	line "some #mon go if"

	para "you want to catch"
	line "more #mon."

	para "Good luck!"
	done
