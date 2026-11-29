extends Level
## Floor 3: lobby safe zone (trader, checkpoint, zero threat) + executive corridor.
## Buy Keycard Lv2 from the trader (20 scrap) to open the emergency elevator = win.
## (Raiders and Floor 4 / roof are cut from the vertical slice.)

func _init() -> void:
	floor_name = "Lantai 3: Lobi Aman & Lantai Eksekutif"
	width_tiles = 72
	player_start_tile = 3


func _layout() -> void:
	# --- Lobby safe zone (x 0..25): no enemies ---
	add_checkpoint(1, 24)
	add_trader(12)
	add_container(6, "Meja resepsionis")
	add_container(20, "Lemari lobi")
	add_desk(23, 1)                                   # barricade decoration
	add_doorway(25)

	# --- Executive corridor (x 26..72) ---
	add_container(30, "Meja eksekutif")
	add_desk(32, 1)
	add_zombie(35, false, 3)
	add_container(40, "Brankas kecil")
	add_desk(42, 1)
	add_zombie(46, true, 2)
	add_container(50, "Lemari arsip", "scrap", 3)
	add_desk(52, 1)
	add_zombie(57, false, 3)
	add_container(60, "Meja direktur")
	add_exit(68, "", "keycard_2", "Lift darurat")      # final exit = win
