extends CanvasLayer
## HUD: status bars (top-left) and a quick-item strip (bottom). Built in code. Designed for a
## 320x180 screen and scaled up to the window size by UiScale, so it is never tiny.
## Add as a CanvasLayer node in your level (a NoiseBar placed under it scales with it).

## Bottom-left icons: "+" = bandages (heal), gear = scrap. Each can be switched off in the Inspector.
const QUICK := [
	{"id": "bandage", "icon": "plus", "color": Color(0.45, 0.95, 0.55)},
	{"id": "scrap", "icon": "gear", "color": Color(0.6, 0.78, 0.95)},
	{"id": "battery", "icon": "battery", "color": Color(0.3, 0.95, 0.85)},
	{"id": "keycard_1", "icon": "key", "color": Color(0.3, 0.85, 0.4)},
	{"id": "keycard_2", "icon": "key", "color": Color(0.9, 0.8, 0.2)},
]

@export_group("Status bars")
## Distance of the bars from the top-left corner (design pixels; the screen is 320x180).
@export var margin := Vector2(6.0, 6.0)
@export var bar_width := 64.0
@export var bar_height := 5.0
## Vertical distance between bars.
@export var row_spacing := 9.0
## Space for the "HP" / "STA" labels left of the bars.
@export var label_width := 20.0
@export var font_size := 6
@export var show_numbers := true

@export_group("Bottom-left icons")
@export var show_quick_items := true
@export var show_bandage := true
@export var show_scrap := true
## Spare flashlight batteries (the BAT bar already shows the charge).
@export var show_battery := false
## Keycards you are holding.
@export var show_keycards := false
## Icon size in design pixels.
@export var quick_cell_size := 12.0
## Space between the icons.
@export var quick_gap := 8.0
@export var quick_bottom_margin := 6.0
@export var show_inventory_hint := true

@export_group("Weapon tiles")
## Tiles in the bottom middle: every weapon you own, the equipped one is outlined. Switch with the
## keys 1-4, the mouse wheel or D-pad left.
@export var show_weapon_tiles := true
@export var weapon_tile_size := 22.0
@export var weapon_tile_gap := 3.0
@export var weapon_tile_bottom_margin := 6.0

var _rows: Dictionary = {}          # name -> {"label", "bar", "num"}
var _battery_low_pct := 20.0
var _battery_pct := 100.0
var _t := 0.0
var _inventory: Inventory
var _quick: Array[Dictionary] = []  # per QUICK entry: root, count
var _hint: Label
var _weapon_tiles: Array[Dictionary] = []   # pool: root, bg, icon, mark, key, frame
var _weapon_name: Label
var _held_folder := "res://assets/arts/held"
var _buffs: BuffManager
var _chips: Array[Dictionary] = []   # pool of buff chips: root, swatch, code, time


func _ready() -> void:
	UiScale.apply(self)
	get_viewport().size_changed.connect(_on_resized)
	_add_row("hp", "HP", Color("c0392b"), 0)
	_add_row("stamina", "STA", Color("f1c40f"), 1)
	_add_row("battery", "BAT", Color(1.0, 0.95, 0.6), 2)
	_add_row("infection", "INF", Color("7dcea0"), 3)   # last: it only shows once Finn is bitten
	_build_quick_strip()

	# Wait one frame so the Player has finished its own _ready()
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		push_warning("HUD: no node in group 'player' found.")
		return

	player.hp_changed.connect(_on_hp_changed)
	player.stamina_changed.connect(_on_stamina_changed)
	player.infection_changed.connect(_on_infection_changed)
	player.battery_changed.connect(_on_battery_changed)

	_on_hp_changed(player.hp, player.balance.player_max_hp)
	_on_stamina_changed(player.stamina, player.balance.player_max_stamina)
	_on_infection_changed(player.infection_pct)
	_battery_low_pct = player.balance.flashlight_low_battery_pct
	_set_row_visible("battery", player.flashlight_available)
	_on_battery_changed(player.battery, player.balance.flashlight_battery_max)

	_buffs = player.buffs
	_held_folder = str(player.get("held_items_folder"))
	_inventory = player.inventory
	_inventory.changed.connect(_refresh_quick)
	_inventory.changed.connect(_refresh_weapons)
	_refresh_quick()
	_refresh_weapons()


func _on_resized() -> void:
	UiScale.apply(self)
	_layout_quick()
	_refresh_weapons()


# ------------------------------------------------------------------ Bars
func _add_row(key: String, text: String, color: Color, index: int) -> void:
	var y := margin.y + index * row_spacing
	var label := _make_label(text, font_size, Color(0.85, 0.85, 0.85))
	label.position = Vector2(margin.x, y - 2.0)
	add_child(label)
	# The bar is two plain rectangles (a ProgressBar has its own minimum height and looks too fat).
	var bar := Control.new()
	bar.position = Vector2(margin.x + label_width, y)
	bar.size = Vector2(bar_width, bar_height)
	add_child(bar)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.65)
	bg.size = Vector2(bar_width, bar_height)
	bar.add_child(bg)
	var fill := ColorRect.new()
	fill.color = color
	fill.size = Vector2(bar_width, bar_height)
	bar.add_child(fill)
	var frame := ReferenceRect.new()
	frame.border_color = Color(1, 1, 1, 0.3)
	frame.border_width = 1.0
	frame.editor_only = false
	frame.size = Vector2(bar_width, bar_height)
	bar.add_child(frame)
	var num := _make_label("", font_size, Color(1, 1, 1, 0.9))
	num.position = Vector2(margin.x + label_width + bar_width + 3.0, y - 2.0)
	num.visible = show_numbers
	add_child(num)
	_rows[key] = {"label": label, "bar": bar, "fill": fill, "num": num}


func _set_row(key: String, current: float, maximum: float) -> void:
	var r: Dictionary = _rows[key]
	var fill: ColorRect = r["fill"]
	fill.size.x = bar_width * clampf(current / maxf(maximum, 0.01), 0.0, 1.0)
	(r["num"] as Label).text = str(int(round(current)))


func _set_row_visible(key: String, shown: bool) -> void:
	var r: Dictionary = _rows[key]
	(r["label"] as Label).visible = shown
	(r["bar"] as Control).visible = shown
	(r["num"] as Label).visible = shown and show_numbers


func _on_hp_changed(current: float, maximum: float) -> void:
	_set_row("hp", current, maximum)


func _on_stamina_changed(current: float, maximum: float) -> void:
	_set_row("stamina", current, maximum)


func _on_battery_changed(current: float, maximum: float) -> void:
	_set_row("battery", current, maximum)
	_battery_pct = current / maxf(maximum, 0.01) * 100.0


func _on_infection_changed(current: float) -> void:
	_set_row("infection", current, 100.0)
	_set_row_visible("infection", current > 0.0)   # only show once bitten


## The battery bar blinks when the charge is low.
func _process(delta: float) -> void:
	_update_chips()
	if not _rows.has("battery"):
		return
	_t += delta
	var bar: Control = _rows["battery"]["bar"]
	if _battery_pct < _battery_low_pct:
		bar.modulate.a = 0.45 + 0.55 * absf(sin(_t * 6.0))
	else:
		bar.modulate.a = 1.0


# ------------------------------------------------------------------ Active buffs
## Small colored chips under the bars: a two-letter code and the seconds left.
func _update_chips() -> void:
	if _buffs == null:
		return
	var act := _buffs.active()
	for i in act.size():
		if i >= _chips.size():
			_chips.append(_make_chip())
		var chip: Dictionary = _chips[i]
		var root: Control = chip["root"]
		root.visible = true
		root.position = Vector2(margin.x + i * 19.0, margin.y + 4.0 * row_spacing + 2.0)
		var b: Dictionary = act[i]
		var c: Color = b["color"]
		(chip["swatch"] as ColorRect).color = c.darkened(0.45) if bool(b["bad"]) else c
		(chip["code"] as Label).text = str(b["short"])
		(chip["time"] as Label).text = str(int(ceil(float(b["left"]))))
		# blink in the last 5 seconds
		root.modulate.a = 1.0 if float(b["left"]) > 5.0 else 0.5 + 0.5 * absf(sin(_t * 8.0))
	for i in range(act.size(), _chips.size()):
		(_chips[i]["root"] as Control).visible = false


func _make_chip() -> Dictionary:
	var root := Control.new()
	root.size = Vector2(17.0, 16.0)
	add_child(root)
	var swatch := ColorRect.new()
	swatch.size = Vector2(17.0, 9.0)
	root.add_child(swatch)
	var code := _make_label("", maxi(font_size - 1, 4), Color.BLACK)
	code.add_theme_constant_override("outline_size", 0)
	code.position = Vector2(1.0, -2.0)
	root.add_child(code)
	var time := _make_label("", maxi(font_size - 1, 4), Color(1, 1, 1, 0.95))
	time.position = Vector2(1.0, 6.0)
	root.add_child(time)
	return {"root": root, "swatch": swatch, "code": code, "time": time}


# ------------------------------------------------------------------ Weapon tiles
func _refresh_weapons() -> void:
	if _inventory == null:
		return
	if _weapon_name == null:
		_weapon_name = _make_label("", font_size, Color(1.0, 0.9, 0.6))
		add_child(_weapon_name)
	var owned: Array[String] = []
	if show_weapon_tiles:
		owned = _inventory.owned_weapons()
	var equipped := _inventory.equipped_id("weapon")
	# With no weapon at all, one "fists" tile is shown as the equipped one.
	var ids: Array[String] = owned.duplicate()
	if ids.is_empty() and show_weapon_tiles:
		ids.append("")
	var d := UiScale.design_size(get_viewport())
	var count := mini(ids.size(), 4)
	var total := count * (weapon_tile_size + weapon_tile_gap) - weapon_tile_gap
	var x0 := (d.x - total) / 2.0
	var y := d.y - weapon_tile_size - weapon_tile_bottom_margin
	for i in count:
		if i >= _weapon_tiles.size():
			_weapon_tiles.append(_make_weapon_tile())
		var t: Dictionary = _weapon_tiles[i]
		var id: String = ids[i]
		var on := id == equipped
		var root: Control = t["root"]
		root.visible = true
		root.position = Vector2(x0 + i * (weapon_tile_size + weapon_tile_gap), y)
		root.modulate.a = 1.0 if on else 0.55
		(t["bg"] as ColorRect).color = Color(0.2, 0.17, 0.1, 0.85) if on else Color(0, 0, 0, 0.6)
		(t["frame"] as ReferenceRect).border_color = Color(1.0, 0.85, 0.4) if on else Color(1, 1, 1, 0.25)
		(t["key"] as Label).text = str(i + 1)
		_set_tile_icon(t, id)
		if on:
			_weapon_name.text = ItemDB.display_name(id) if id != "" else "Fists"
	for i in range(count, _weapon_tiles.size()):
		(_weapon_tiles[i]["root"] as Control).visible = false
	_weapon_name.visible = count > 0
	_weapon_name.position = Vector2(d.x * 0.5 - _weapon_name.get_minimum_size().x * 0.5, y - 7.0)


func _set_tile_icon(t: Dictionary, id: String) -> void:
	var icon: TextureRect = t["icon"]
	var mark: Label = t["mark"]
	var tex: Texture2D = null
	if id != "":
		tex = ItemDB.icon_of(id)
		if tex == null:
			tex = ItemDB.held_of(id)
		if tex == null:
			var path := "%s/%s.png" % [_held_folder, id]
			if ResourceLoader.exists(path):
				tex = load(path) as Texture2D
	if tex != null:
		icon.texture = tex
		icon.visible = true
		mark.visible = false
	else:
		icon.visible = false
		mark.visible = true
		mark.text = ItemDB.display_name(id).substr(0, 2).to_upper() if id != "" else "--"
		mark.add_theme_color_override("font_color", ItemDB.color_of(id) if id != "" else Color(0.8, 0.8, 0.8))


func _make_weapon_tile() -> Dictionary:
	var s := weapon_tile_size
	var root := Control.new()
	root.size = Vector2(s, s)
	add_child(root)
	var bg := ColorRect.new()
	bg.size = Vector2(s, s)
	root.add_child(bg)
	var icon := TextureRect.new()
	icon.position = Vector2(2, 2)
	icon.size = Vector2(s - 4.0, s - 4.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(icon)
	var mark := _make_label("", font_size + 1, Color.WHITE)
	mark.position = Vector2(3, 3)
	root.add_child(mark)
	var key := _make_label("", maxi(font_size - 1, 4), Color(0.8, 0.8, 0.85))
	key.position = Vector2(2, -2)
	root.add_child(key)
	var frame := ReferenceRect.new()
	frame.size = Vector2(s, s)
	frame.border_width = 1.0
	frame.editor_only = false
	root.add_child(frame)
	return {"root": root, "bg": bg, "icon": icon, "mark": mark, "key": key, "frame": frame}


# ------------------------------------------------------------------ Bottom-left icons
func _wanted(id: String) -> bool:
	match id:
		"bandage":
			return show_bandage
		"scrap":
			return show_scrap
		"battery":
			return show_battery
	return show_keycards


func _build_quick_strip() -> void:
	for q in QUICK:
		var root := Control.new()
		root.size = Vector2(quick_cell_size, quick_cell_size)
		add_child(root)
		var icon := Control.new()
		icon.size = Vector2(quick_cell_size, quick_cell_size)
		icon.draw.connect(_draw_icon.bind(icon, q["icon"], q["color"]))
		root.add_child(icon)
		var count := _make_label("", font_size, Color(1.0, 1.0, 1.0))
		count.position = Vector2(quick_cell_size + 2.0, -2.0)
		root.add_child(count)
		_quick.append({"root": root, "count": count})
	_hint = _make_label("[Tab] Inventory", maxi(font_size - 1, 4), Color(0.6, 0.6, 0.65))
	_hint.visible = show_inventory_hint and show_quick_items
	add_child(_hint)
	_layout_quick()


func _layout_quick() -> void:
	var d := UiScale.design_size(get_viewport())
	var x := margin.x
	var y := d.y - quick_cell_size - quick_bottom_margin
	for i in _quick.size():
		var root: Control = _quick[i]["root"]
		if not root.visible:
			continue
		root.position = Vector2(x, y)
		var label: Label = _quick[i]["count"]
		x += quick_cell_size + 2.0 + label.get_minimum_size().x + quick_gap
	if _hint != null:
		_hint.position = Vector2(d.x - 62.0, d.y - 11.0)


func _refresh_quick() -> void:
	if _inventory == null:
		return
	for i in _quick.size():
		var q: Dictionary = QUICK[i]
		var n := _inventory.count_of(q["id"])
		var root: Control = _quick[i]["root"]
		root.visible = show_quick_items and _wanted(q["id"]) and (n > 0 or q["id"] == "bandage" or q["id"] == "scrap")
		root.modulate.a = 1.0 if n > 0 else 0.4
		(_quick[i]["count"] as Label).text = str(n)
	_layout_quick()


func _draw_icon(ctl: Control, kind: String, color: Color) -> void:
	var s := ctl.size.x
	var c := Vector2(s, s) * 0.5
	match kind:
		"plus":
			var t := maxf(s * 0.3, 2.0)
			ctl.draw_rect(Rect2(c.x - t * 0.5, 0.5, t, s - 1.0), color)
			ctl.draw_rect(Rect2(0.5, c.y - t * 0.5, s - 1.0, t), color)
		"gear":
			var pts := PackedVector2Array()
			var r_out := s * 0.5
			var r_in := s * 0.36
			for k in 8:
				var a := TAU / 8.0 * k
				pts.append(c + Vector2.from_angle(a - 0.22) * r_in)
				pts.append(c + Vector2.from_angle(a - 0.13) * r_out)
				pts.append(c + Vector2.from_angle(a + 0.13) * r_out)
				pts.append(c + Vector2.from_angle(a + 0.22) * r_in)
			ctl.draw_colored_polygon(pts, color)
			ctl.draw_circle(c, s * 0.16, Color(0.05, 0.05, 0.07))
		"battery":
			ctl.draw_rect(Rect2(s * 0.3, s * 0.12, s * 0.4, s * 0.84), color)
			ctl.draw_rect(Rect2(s * 0.4, 0.0, s * 0.2, s * 0.14), color)
		_:
			ctl.draw_rect(Rect2(0.0, s * 0.25, s, s * 0.5), color)
			ctl.draw_rect(Rect2(s * 0.12, s * 0.38, s * 0.3, s * 0.12), Color(0, 0, 0, 0.5))


func _make_label(text: String, font_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", UiFont.regular())
	l.add_theme_font_size_override("font_size", font_px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 2)
	return l
