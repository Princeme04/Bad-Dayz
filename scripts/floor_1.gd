extends Level
## Floor 1: generator room + maintenance storage. Easy intro (GDD 3.4 / 3.5).
## Teaches: crouch/noise ring, bashing a jammed door, looting, one lone zombie at a time.

func _init() -> void:
	floor_name = "Lantai 1: Ruang Generator"
	width_tiles = 64
	player_start_tile = 3


func _layout() -> void:
	# --- Generator room (x 0..16) ---
	add_desk(10, 3)                                   # the generator; jump on top of it
	add_container(5, "Suku cadang", "scrap", 3)
	add_container(8, "Laci")
	add_container(14, "Kotak peralatan")
	add_door(16, Door.Kind.JAMMED)                    # bashing = 12 m noise (zombie is out of range)

	# --- Maintenance corridor (x 17..38) ---
	add_container(20, "Lemari")
	add_desk(22, 1)
	add_container(29, "Kabinet")
	add_zombie(33, false, 3)                          # first zombie: alone, easy
	add_doorway(38)

	# --- Storage (x 39..64) ---
	add_container(42, "Rak 1")
	add_container(46, "Rak 2", "scrap", 3)
	add_zombie(50, false, 3)
	add_container(54, "Rak 3")
	add_container(58, "Rak 4")
	add_exit(61, "res://scenes/floor_2.tscn", "", "Tangga ke lantai 2")
