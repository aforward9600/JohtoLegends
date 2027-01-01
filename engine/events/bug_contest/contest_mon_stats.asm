GenerateContestMonStats:
; GeneratePartyMonStats takes the destination in hl, which farcall overwrites,
; so this stub has to sit in its bank.
	ld hl, wContestMon
	jp GeneratePartyMonStats
