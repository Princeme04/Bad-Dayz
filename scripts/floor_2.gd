extends Level
## Floor 2: cubicle maze, server room, security door + alarm bottleneck (GDD 3.4 / 3.5).
## Needs Keycard Lv1 (server room terminal) to pass the security door. Entering the zone
## behind the door triggers the alarm: run for the stairs over the desks.

func _init() -> void:
	floor_name = "Lantai 2: Bilik Kantor & Ruang Server"
	width_tiles = 96
	player_start_tile = 3


func _layout() -> void:
	# --- Cubicle maze (x 0..45): desks are cubicle walls, jump over them ---
	for x in [10, 18, 26, 34]:
		add_desk(x, 1)
	for x in [6, 14, 30, 38, 42]:
		add_container(x, "Meja kantor")
	add_container(22, "Laci arsip", "scrap", 3)
	add_zombie(16, false, 3)
	add_zombie(25, false, 3)
	add_zombie(37, true, 2)                           # urban zombie: 120 HP, faster
	add_doorway(45)

	# --- Server room (x 46..71) ---
	add_desk(50, 3)                                   # server racks
	add_desk(58, 3)
	add_container(48, "Terminal")
	add_container(54, "Kabinet server")
	add_container(62, "Laci arsip", "scrap", 3)
	add_container(66, "Terminal admin", "keycard_1")  # the Level 1 keycard
	add_zombie(60, false, 3)

	# --- Security door + alarm bottleneck (x 72..96) ---
	add_door(72, Door.Kind.KEYCARD, "keycard_1")
	add_alarm(73, 76)
	add_container(78, "Meja satpam")
	add_desk(80, 1)
	add_zombie(84, false, 2)
	add_desk(86, 1)
	add_container(90, "Loker")
	add_exit(93, "res://scenes/floor_3.tscn", "", "Tangga ke lantai 3")
