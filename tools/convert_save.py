#!/usr/bin/env python3
"""
Usage: python3 convert_save.py old.sav [new.sav]

Converts a save file from before the new storage system (Johto Legends with the
original PC) to the current save format. All versions of the game are supported.
It also moves the Call key items to the PPS: each Call in the bag is taken out
and unlocked in the PPS, a Call registered to Select is unregistered, and the
Pokégear gets the PPS card.

The old file is never modified. The converted one is written to new.sav, or next
to the old one as "<name>-converted.sav". Existing files are never overwritten.

The addresses are those of the last version with the old PC (commit 800f20e7) and
of the storage system's first version. If sram.asm changes, update NEW_* here.
"""

import os
import sys

SAVE_SIZE = 0x8000 # anything after this (such as the clock) is kept as it is

NUM_BOXES = 20
MONS_PER_BOX = 20
NAME_LENGTH = 11 # also MON_NAME_LENGTH
BOX_NAME_LENGTH = 9
BOXMON_LENGTH = 32
EGG = 0xfd

# highest indexes that the old version had
NUM_POKEMON = 402
NUM_ATTACKS = 431


def sram(bank, address):
	return bank * 0x2000 + address - 0xa000


# Unchanged parts of the save
CHECK_VALUE_1 = sram(1, 0xa008), 99
CHECK_VALUE_2 = sram(1, 0xab8e), 127
SAVE_DATA = sram(1, 0xa009), sram(1, 0xab8c)
SAVE_CHECKSUM = sram(1, 0xab8c)
TABLES = sram(0, 0xbd00), sram(0, 0xc000)
TABLES_CHECKSUM = sram(1, 0xab8a)
BOX_NAMES = sram(1, 0xa6ba) # unused in the new version, and always blank there

# Old storage system: (first box, number of boxes, first index list)
OLD_BOX_GROUPS = [
	(sram(2, 0xa000), 7, sram(2, 0xbe30)),
	(sram(3, 0xa000), 7, sram(3, 0xbe30)),
	(sram(0, 0xaac3), 4, sram(0, 0xbc03)),
	(sram(1, 0xb6ed), 2, sram(1, 0xbf8d)),
]
OLD_BOX_LENGTH = 0x450
OLD_BOX_MONS = 1 + MONS_PER_BOX + 1
OLD_BOX_OTS = OLD_BOX_MONS + BOXMON_LENGTH * MONS_PER_BOX
OLD_BOX_NICKNAMES = OLD_BOX_OTS + NAME_LENGTH * MONS_PER_BOX

# Link battle records, Hall of Fame, mobile data and Battle Tower. They came after
# the active box, which no longer exists.
OLD_MOVED_DATA = sram(1, 0xafdf), sram(1, 0xb6ed)
NEW_MOVED_DATA = sram(1, 0xab8f)

# New storage system (see constants/pc_constants.asm)
NEW_BOXES = sram(1, 0xb29d)
NEW_BOX_LENGTH = MONS_PER_BOX + (MONS_PER_BOX + 7) // 8 + BOX_NAME_LENGTH + 1
NEW_BACKUP_BOXES = NEW_BOXES + NEW_BOX_LENGTH * NUM_BOXES
SAVEMON_LENGTH = 48
SAVEMON_NICKNAME = 31
# (first entry, number of entries) for each section of the two databases
NEW_DATABASES = [
	[(sram(2, 0xa000), 170), (sram(1, 0xb7c6), 43), (sram(0, 0xaac3), 27)],
	[(sram(3, 0xa000), 170), (sram(0, 0xafd3), 70)],
]
# the parts of SRAM that the new storage system uses
NEW_STORAGE_AREAS = [
	(sram(0, 0xaac3), sram(0, 0xbd00)),
	(NEW_BOXES, sram(1, 0xc000)),
	(sram(2, 0xa000), sram(2, 0xc000)),
	(sram(3, 0xa000), sram(3, 0xc000)),
]
# Player data (wPlayerData, saved at sPlayerData). Its layout is the same in both
# versions; the PPS flags byte was unused before.
def player_data(wram_address):
	return sram(1, 0xa009) + wram_address - 0xd47f # wPlayerData
NUM_KEY_ITEMS = player_data(0xd8c4) # wNumKeyItems, then wKeyItems, then $ff
MAX_KEY_ITEMS = 25
POKEGEAR_FLAGS = player_data(0xd98b) # wPokegearFlags
POKEGEAR_OBTAINED_F = 7
POKEGEAR_PPS_CARD_F = 3
PPS_FLAGS = player_data(0xd98e) # wPPSFlags
WHICH_REGISTERED_ITEM = player_data(0xd98f) # wWhichRegisteredItem
REGISTERED_ITEM = player_data(0xd990) # wRegisteredItem
# Call item ids, in PPS row order (PPS_*_F in constants/wram_constants.asm).
# The same in both versions. (The comments in item_constants.asm are out of date.)
PPS_CALLS = [
	0xae, # PIDGEOT_CALL
	0xa8, # VOLTORB_CALL
	0xa6, # SCYTHER_CALL
	0xa7, # GOLEM_CALL
	0xa9, # MACHAMP_CALL
	0xaa, # SNUBBULLCALL
	0xab, # LAPRAS_CALLA
]

# see data/pc/default_box_themes.asm
DEFAULT_THEMES = [18, 16, 17, 19, 8, 20, 7, 9, 13, 10, 11, 12, 21, 14, 22, 23, 15, 0, 1, 2]


class ConversionError(Exception):
	pass


def checksum(data):
	return (sum(data) & 0xffff).to_bytes(2, 'little')


def check_old_save(save):
	if len(save) < SAVE_SIZE:
		raise ConversionError('This is not a save file for this game, it is too small.')
	for address, value in (CHECK_VALUE_1, CHECK_VALUE_2):
		if save[address] != value:
			raise ConversionError('There is no saved game in this file.')
	if (save[SAVE_CHECKSUM:SAVE_CHECKSUM + 2] != checksum(save[slice(*SAVE_DATA)])
		or save[TABLES_CHECKSUM:TABLES_CHECKSUM + 2] != checksum(save[slice(*TABLES)])):
		raise ConversionError('The saved game is corrupted, or it is from another game.')
	if not any(save[BOX_NAMES:BOX_NAMES + BOX_NAME_LENGTH * NUM_BOXES]):
		raise ConversionError('This save file already uses the new storage system. There is nothing to convert.')

	# Loading an unconverted save in the new version makes both copies of the new
	# boxes identical, which damages the data that used to be there.
	boxes = save[NEW_BOXES:NEW_BACKUP_BOXES]
	if any(boxes) and boxes == save[NEW_BACKUP_BOXES:NEW_BACKUP_BOXES + len(boxes)]:
		raise ConversionError('This save file was opened in the new version before it was converted, '
			'which damages it. Please convert a copy from before that.')


def encode_name(name, length):
	"""Same as EncodeBufferMonName: 7-bit characters, with three replacements."""
	name = name[:length].split(b'\x50')[0].ljust(length, b'\x50')
	replacements = {0x7f: 0xba, 0x50: 0xbb, 0x00: 0xbc}
	return bytes(replacements.get(char, char) & 0x7f for char in name)


def encode_mon(mon, index, is_egg, nickname, ot):
	"""Same as EncodeBufferMon. Boxes already had 16-bit moves in this format."""
	experience = bytearray(mon[8:11])
	if experience[0] & 0x80:
		experience = bytearray(3)
	if is_egg:
		experience[0] |= 0x80
	data = bytearray()
	data.append(index & 0xff)
	data += mon[1:8] # item, moves, ID
	data += experience
	data += mon[11:19] # EVs, caught time, ability
	data += mon[21:32] # DVs, PP Ups and high bits of moves, happiness to level
	data.append(index >> 8)
	assert len(data) == SAVEMON_NICKNAME
	data += encode_name(nickname, NAME_LENGTH - 1)
	data += encode_name(ot, 7)
	assert len(data) == SAVEMON_LENGTH

	# Same as ChecksumBufferMon
	running = total = 127
	for byte in data:
		running = (running + byte) & 0xffff
		total = (total + running) & 0xffff
	for bit in range(16):
		if total & (0x8000 >> bit):
			data[SAVEMON_NICKNAME + bit] |= 0x80
	return bytes(data)


def read_old_box(save, number):
	"""Returns a list with the encoded Pokémon of a box."""
	box = number
	for start, count, indexes in OLD_BOX_GROUPS:
		if box < count:
			break
		box -= count
	start += box * OLD_BOX_LENGTH
	indexes += box * MONS_PER_BOX * 2
	box = save[start:start + OLD_BOX_LENGTH]

	count = box[0]
	if count > MONS_PER_BOX or box[1 + count] != 0xff:
		raise ConversionError(f'Box {number + 1} is damaged, or this save file is from a version that is too old.')
	mons = []
	for slot in range(count):
		def entry(base, length):
			return box[base + slot * length:base + (slot + 1) * length]
		mon = entry(OLD_BOX_MONS, BOXMON_LENGTH)
		index = int.from_bytes(save[indexes + slot * 2:indexes + slot * 2 + 2], 'little')
		moves = [low | (high & 0x3f) << 8 for low, high in zip(mon[2:6], mon[23:27])]
		if not 1 <= index <= NUM_POKEMON or max(moves) > NUM_ATTACKS or not 1 <= mon[31] <= 100:
			raise ConversionError(f'Pokémon {slot + 1} in box {number + 1} is damaged. '
				'Please release it in the old version, save, and try again.')
		mons.append(encode_mon(mon, index, box[1 + slot] == EGG,
			entry(OLD_BOX_NICKNAMES, NAME_LENGTH), entry(OLD_BOX_OTS, NAME_LENGTH)))
	return mons


def move_calls_to_pps(new):
	"""Takes the Calls out of the key items and unlocks them in the PPS.
	Returns the number of Calls moved."""
	count = new[NUM_KEY_ITEMS]
	items = new[NUM_KEY_ITEMS + 1:NUM_KEY_ITEMS + 1 + count]
	if count > MAX_KEY_ITEMS or new[NUM_KEY_ITEMS + 1 + count] != 0xff:
		raise ConversionError('The key items are damaged, or this save file is from a version that is too old.')
	pps = 0
	for row, item in enumerate(PPS_CALLS):
		if item in items:
			pps |= 1 << row
	kept = bytes(item for item in items if item not in PPS_CALLS)
	new[NUM_KEY_ITEMS:NUM_KEY_ITEMS + MAX_KEY_ITEMS + 2] = (
		bytes([len(kept)]) + kept + b'\xff').ljust(MAX_KEY_ITEMS + 2, b'\x00')
	new[PPS_FLAGS] = pps
	if new[REGISTERED_ITEM] in PPS_CALLS:
		new[WHICH_REGISTERED_ITEM] = 0
		new[REGISTERED_ITEM] = 0
	if new[POKEGEAR_FLAGS] & 1 << POKEGEAR_OBTAINED_F:
		new[POKEGEAR_FLAGS] |= 1 << POKEGEAR_PPS_CARD_F
	return bin(pps).count('1')


def convert(save):
	"""Returns the converted save, the number of Pokémon in each box, and the
	number of Calls moved to the PPS."""
	check_old_save(save)
	boxes = [read_old_box(save, number) for number in range(NUM_BOXES)]

	new = bytearray(save)
	new[NEW_MOVED_DATA:NEW_MOVED_DATA + OLD_MOVED_DATA[1] - OLD_MOVED_DATA[0]] = save[slice(*OLD_MOVED_DATA)]
	for start, end in NEW_STORAGE_AREAS:
		new[start:end] = bytes(end - start)

	# Entries are used in order: all of the first database, then the second.
	free = [(database, address + entry * SAVEMON_LENGTH)
		for database, sections in enumerate(NEW_DATABASES)
		for address, count in sections
		for entry in range(count)]
	numbers = [0, 0]
	summary = []
	for number, mons in enumerate(boxes):
		entries = bytearray(MONS_PER_BOX)
		banks = bytearray((MONS_PER_BOX + 7) // 8)
		for slot, mon in enumerate(mons):
			database, address = free.pop(0)
			numbers[database] += 1
			new[address:address + SAVEMON_LENGTH] = mon
			entries[slot] = numbers[database]
			banks[slot // 8] |= database << slot % 8
		name = save[BOX_NAMES + number * BOX_NAME_LENGTH:BOX_NAMES + (number + 1) * BOX_NAME_LENGTH]
		name = name.split(b'\x50')[0].ljust(BOX_NAME_LENGTH, b'\x50')
		box = entries + banks + name + bytes([DEFAULT_THEMES[number]])
		assert len(box) == NEW_BOX_LENGTH
		for base in (NEW_BOXES, NEW_BACKUP_BOXES):
			new[base + number * NEW_BOX_LENGTH:base + (number + 1) * NEW_BOX_LENGTH] = box
		summary.append(len(mons))

	new[BOX_NAMES:BOX_NAMES + BOX_NAME_LENGTH * NUM_BOXES] = bytes(BOX_NAME_LENGTH * NUM_BOXES)
	calls = move_calls_to_pps(new)
	new[SAVE_CHECKSUM:SAVE_CHECKSUM + 2] = checksum(new[slice(*SAVE_DATA)])
	assert len(new) == len(save)
	return bytes(new), summary, calls


def main():
	if len(sys.argv) not in (2, 3) or sys.argv[1] in ('-h', '--help'):
		print(__doc__.strip())
		return 1
	old_name = sys.argv[1]
	new_name = sys.argv[2] if len(sys.argv) == 3 else os.path.splitext(old_name)[0] + '-converted.sav'
	try:
		with open(old_name, 'rb') as file:
			save = file.read()
		new, summary, calls = convert(save)
		with open(new_name, 'xb') as file:
			file.write(new)
	except ConversionError as error:
		print(f'Not converted: {error}')
		return 1
	except FileExistsError:
		print(f'Not converted: {new_name} already exists. Please move or rename it first.')
		return 1
	except OSError as error:
		print(f'Not converted: {error}')
		return 1
	for number, count in enumerate(summary):
		if count:
			print(f'Box {number + 1}: {count} Pokémon')
	print(f'Moved {calls} Calls from the bag to the PPS.')
	print(f'Converted {sum(summary)} boxed Pokémon. The new save file is {new_name}')
	print('Keep the old one as a backup. To use the new one, give it the same name as the new ROM.')
	print('After continuing, leave the map that you are on before talking to anyone.')
	return 0


if __name__ == '__main__':
	sys.exit(main())
