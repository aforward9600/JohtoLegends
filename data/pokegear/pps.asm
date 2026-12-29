; PPS rows, in PPS_*_F order (constants/wram_constants.asm)

PPSRowEffects:
	table_width 2, PPSRowEffects
; all in BANK(PidgeotCallEffect)
	dw PidgeotCallEffect  ; Fly
	dw VoltorbCallEffect  ; Flash
	dw ScytherCallEffect  ; Cut
	dw GolemCallEffect    ; Rock Smash
	dw MachampCallEffect  ; Strength
	dw SnubbullCallEffect ; Headbutt
	dw LaprasCallAEffect  ; Surf
	assert_table_length NUM_PPS_ROWS

; each row shows its item's description
PPSRowItems:
	table_width 1, PPSRowItems
	db PIDGEOT_CALL
	db VOLTORB_CALL
	db SCYTHER_CALL
	db GOLEM_CALL
	db MACHAMP_CALL
	db SNUBBULLCALL
	db LAPRAS_CALLA
	assert_table_length NUM_PPS_ROWS

PPSRowSpecies:
	table_width 2, PPSRowSpecies
	dw PIDGEOT
	dw VOLTORB
	dw SCYTHER
	dw GOLEM
	dw MACHAMP
	dw SNUBBULL
	dw LAPRAS
	assert_table_length NUM_PPS_ROWS

PPSRowNames:
	db "Pidgeot Call@"
	db "Voltorb Call@"
	db "Scyther Call@"
	db "Golem Call@"
	db "Machamp Call@"
	db "Snubbull Call@"
	db "Lapras Call@"

PPSLockedName:
	db "----------@"
