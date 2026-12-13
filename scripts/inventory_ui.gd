class_name InventoryUI
extends CanvasLayer
## Resident Evil 4 style inventory screen: a tile grid for the bag plus Weapon / Armor / Head /
## Accessory slots. Opens with Tab, I or the gamepad Back button and PAUSES the game.
## Created by the Player in code.
##
## Mouse:   click = pick up / put down, right click = rotate (carrying) or quick equip,
##          Delete = drop the item you carry or point at.
## Gamepad: D-pad / stick = move, A = pick up / put down, Y = rotate, X = quick equip,
##          RB = drop, B = put back / close.

@export var cell_px := 14
@export var accent := Color(0.8, 0.12, 0.1)

const SLOT_W := 56.0
const SLOT_H := 22.0
const SLOT_GAP := 2.0
const INFO_H := 36.0

var player: Node
var inventory: Inventory

var _open := false
var _view: Control
var _zone := "grid"            # "grid" or "equip"
var _cell := Vector2i.ZERO     # cursor cell in the grid
var _slot := 0                 # cursor slot in the equipment column
var _held: Dictionary = {}     # carried item: id, count, rot, and where it came from
var _msg := ""
var _msg_left := 0.0
var _origin := Vector2.ZERO    # top-left of the panel in design pixels


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keeps working while the game is paused
	layer = 30
	visible = false
	_view = Control.new()
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # keep pixel art crisp
	add_child(_view)
	_view.draw.connect(_on_draw)
	if player != null:
		inventory = player.get("inventory")
	if inventory != null:
		inventory.changed.connect(_on_inventory_changed)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _exit_tree() -> void:
	if _open and is_inside_tree():
		get_tree().paused = false


func is_open() -> bool:
	return _open


# ------------------------------------------------------------------ Open / close
func _can_open() -> bool:
	if player == null or not is_instance_valid(player) or inventory == null:
		return false
	if bool(player.get("is_dead")) or bool(player.get("input_locked")) or bool(player.get("movement_locked")):
		return false
	return not get_tree().paused


func _open_screen() -> void:
	_open = true
	visible = true
	get_tree().paused = true
	get_tree().call_group("screen_text", "hide")   # hide "[E] Search" and pop-ups
	_zone = "grid"
	_cell = Vector2i(clampi(_cell.x, 0, inventory.cols - 1), clampi(_cell.y, 0, inventory.rows - 1))
	_msg = ""
	_layout()


func _close_screen() -> void:
	_return_held()
	_open = false
	visible = false
	get_tree().paused = false
	get_tree().call_group("screen_text", "show")


func _layout() -> void:
	UiScale.apply(self)
	var d := UiScale.design_size(get_viewport())
	_view.position = Vector2.ZERO
	_view.size = d
	_origin = ((d - _panel_size()) / 2.0).floor()
	_view.queue_redraw()


func _panel_size() -> Vector2:
	var w := 8.0 + SLOT_W + 8.0 + Inventory.MAX_COLS * cell_px + 8.0
	var h := 14.0 + 4.0 * (SLOT_H + SLOT_GAP) + 6.0 + INFO_H + 6.0
	return Vector2(w, h)


func _grid_pos() -> Vector2:
	return _origin + Vector2(8.0 + SLOT_W + 8.0, 14.0)


func _slot_rect(i: int) -> Rect2:
	return Rect2(_origin + Vector2(8.0, 14.0 + i * (SLOT_H + SLOT_GAP)), Vector2(SLOT_W, SLOT_H))


func _info_rect() -> Rect2:
	return Rect2(_origin + Vector2(8.0, 14.0 + 4.0 * (SLOT_H + SLOT_GAP) + 6.0),
			Vector2(_panel_size().x - 16.0, INFO_H))


func _entry_rect(e: Dictionary) -> Rect2:
	var s := inventory.size_of_entry(e)
	return Rect2(_grid_pos() + Vector2(int(e["x"]), int(e["y"])) * cell_px, Vector2(s) * cell_px)


# ------------------------------------------------------------------ Input
func _process(delta: float) -> void:
	if _open:
		_msg_left = maxf(_msg_left - delta, 0.0)
		_view.queue_redraw()


func _input(event: InputEvent) -> void:
	if not _open:
		if event.is_action_pressed("inv_toggle") and _can_open():
			_open_screen()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("inv_toggle"):
		_close_screen()
	elif event.is_action_pressed("ui_cancel"):
		if _held.is_empty():
			_close_screen()
		else:
			_return_held()
	elif event is InputEventMouseMotion:
		_mouse_to_cursor()
	elif event is InputEventMouseButton and event.pressed:
		_mouse_to_cursor()
		if event.button_index == MOUSE_BUTTON_LEFT:
			_primary()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if _held.is_empty():
				_quick()
			else:
				_rotate()
	elif event.is_action_pressed("ui_accept"):
		_primary()
	elif event.is_action_pressed("inv_rotate"):
		_rotate()
	elif event.is_action_pressed("inv_quick"):
		_quick()
	elif event.is_action_pressed("inv_drop"):
		_drop()
	elif event.is_action_pressed("ui_left", true):
		_move(Vector2i(-1, 0))
	elif event.is_action_pressed("ui_right", true):
		_move(Vector2i(1, 0))
	elif event.is_action_pressed("ui_up", true):
		_move(Vector2i(0, -1))
	elif event.is_action_pressed("ui_down", true):
		_move(Vector2i(0, 1))
	_view.queue_redraw()


func _mouse_to_cursor() -> void:
	var m := _view.get_local_mouse_position()
	var gp := _grid_pos()
	var grid := Rect2(gp, Vector2(inventory.cols, inventory.rows) * cell_px)
	if grid.has_point(m):
		_zone = "grid"
		_cell = Vector2i(int((m.x - gp.x) / cell_px), int((m.y - gp.y) / cell_px))
		return
	for i in 4:
		if _slot_rect(i).has_point(m):
			_zone = "equip"
			_slot = i
			return


func _move(dir: Vector2i) -> void:
	if _zone == "grid":
		if _cell.x + dir.x < 0:
			_zone = "equip"
			_slot = clampi(_cell.y, 0, 3)
			return
		_cell = Vector2i(clampi(_cell.x + dir.x, 0, inventory.cols - 1),
				clampi(_cell.y + dir.y, 0, inventory.rows - 1))
	else:
		if dir.x > 0:
			_zone = "grid"
			_cell = Vector2i(0, clampi(_slot, 0, inventory.rows - 1))
			return
		_slot = clampi(_slot + dir.y, 0, 3)


# ------------------------------------------------------------------ Actions
func _say(text: String) -> void:
	_msg = text
	_msg_left = 2.2


func _primary() -> void:
	if _held.is_empty():
		_pick_up()
	else:
		_put_down()


func _pick_up() -> void:
	if _zone == "grid":
		var e := inventory.entry_at(_cell.x, _cell.y)
		if e.is_empty():
			return
		var t := inventory.take_entry(int(e["uid"]))
		_held = {"id": t["id"], "count": int(t["count"]), "rot": bool(t.get("rot", false)),
				"from_zone": "grid", "from_x": int(t["x"]), "from_y": int(t["y"]),
				"from_rot": bool(t.get("rot", false))}
	else:
		var sname: String = Inventory.SLOT_NAMES[_slot]
		var id := inventory.equipped_id(sname)
		if id == "":
			return
		inventory.set_equipped(sname, "")
		_held = {"id": id, "count": 1, "rot": false, "from_zone": "equip", "from_slot": _slot}


func _put_down() -> void:
	var id: String = _held["id"]
	if _zone == "equip":
		var sname: String = Inventory.SLOT_NAMES[_slot]
		if ItemDB.slot_of(id) != sname:
			_say("That does not fit the %s slot." % ItemDB.SLOT_LABELS[sname])
			return
		var old := inventory.equipped_id(sname)
		inventory.set_equipped(sname, id)
		if old == "":
			_held = {}
		else:
			_held = {"id": old, "count": 1, "rot": false, "from_zone": "equip", "from_slot": _slot}
		return
	var rot: bool = _held["rot"]
	var a := _anchor_for(id, rot)
	if inventory.can_place(id, a.x, a.y, rot):
		inventory.place_entry({"id": id, "count": int(_held["count"])}, a.x, a.y, rot)
		_held = {}
		return
	var over := inventory.overlapping(id, a.x, a.y, rot)
	if over.size() == 1 and inventory.fits_bounds(id, a.x, a.y, rot):
		var o: Dictionary = over[0]
		if o["id"] == id and ItemDB.stack_size(id) > 1:
			var room: int = ItemDB.stack_size(id) - int(o["count"])
			if room <= 0:
				_say("That stack is full.")
				return
			var moved := mini(room, int(_held["count"]))
			o["count"] = int(o["count"]) + moved
			_held["count"] = int(_held["count"]) - moved
			inventory.changed.emit()
			if int(_held["count"]) <= 0:
				_held = {}
			return
		# Swap: lift the other item, put the carried one down, carry the other one.
		var t := inventory.take_entry(int(o["uid"]))
		if inventory.can_place(id, a.x, a.y, rot):
			inventory.place_entry({"id": id, "count": int(_held["count"])}, a.x, a.y, rot)
			_held = {"id": t["id"], "count": int(t["count"]), "rot": bool(t.get("rot", false)),
					"from_zone": "grid", "from_x": int(t["x"]), "from_y": int(t["y"]),
					"from_rot": bool(t.get("rot", false))}
		else:
			inventory.place_entry(t, int(t["x"]), int(t["y"]), bool(t.get("rot", false)))
			_say("There is no room for that.")
		return
	_say("There is no room for that.")


func _rotate() -> void:
	if _held.is_empty():
		return
	var s := ItemDB.size_of(str(_held["id"]))
	if s.x != s.y:
		_held["rot"] = not bool(_held["rot"])


func _quick() -> void:
	if not _held.is_empty():
		return
	if _zone == "grid":
		var e := inventory.entry_at(_cell.x, _cell.y)
		if e.is_empty():
			return
		var use := ItemDB.use_of(str(e["id"]))
		if use != "":
			player.buffs.apply(use)
			inventory.consume_one(int(e["uid"]))
			_say("Used %s." % ItemDB.display_name(str(e["id"])))
			return
		if ItemDB.slot_of(str(e["id"])) == "":
			_say("That cannot be used or equipped.")
			return
		var err := inventory.quick_equip(int(e["uid"]))
		if err != "":
			_say(err)
	else:
		var err := inventory.unequip(Inventory.SLOT_NAMES[_slot])
		if err != "":
			_say(err)


func _drop() -> void:
	var id := ""
	var count := 0
	if not _held.is_empty():
		id = str(_held["id"])
		count = int(_held["count"])
		_held = {}
	elif _zone == "grid":
		var e := inventory.entry_at(_cell.x, _cell.y)
		if e.is_empty():
			return
		var t := inventory.take_entry(int(e["uid"]))
		id = str(t["id"])
		count = int(t["count"])
	if id == "":
		return
	_drop_on_floor(id, count)
	_say("Dropped %s." % ItemDB.display_name(id))


func _drop_on_floor(id: String, count: int) -> void:
	var facing: float = float(player.get("facing")) if player.get("facing") != null else 1.0
	var pos: Vector2 = (player as Node2D).global_position + Vector2(facing * 26.0, 0.0)
	Pickup.spawn(get_tree().current_scene, pos, id, count)


## Puts the carried item back where it came from (or anywhere it fits, or on the floor).
func _return_held() -> void:
	if _held.is_empty():
		return
	var id: String = _held["id"]
	var count: int = _held["count"]
	if _held.get("from_zone", "") == "equip":
		var sname: String = Inventory.SLOT_NAMES[int(_held["from_slot"])]
		if inventory.equipped_id(sname) == "":
			inventory.set_equipped(sname, id)
			_held = {}
			return
	else:
		var fr: bool = bool(_held.get("from_rot", false))
		if inventory.place_entry({"id": id, "count": count}, int(_held["from_x"]), int(_held["from_y"]), fr):
			_held = {}
			return
	var left := inventory.add_item(id, count)
	if left > 0:
		_drop_on_floor(id, left)
	_held = {}


func _on_inventory_changed() -> void:
	if _view != null:
		_view.queue_redraw()


## Top-left tile for the carried item so it is centred on the cursor, kept inside the bag.
func _anchor_for(id: String, rot: bool) -> Vector2i:
	var d := inventory.dims_of(id, rot)
	var a := _cell - Vector2i(int((d.x - 1) * 0.5), int((d.y - 1) * 0.5))
	return Vector2i(clampi(a.x, 0, maxi(inventory.cols - d.x, 0)), clampi(a.y, 0, maxi(inventory.rows - d.y, 0)))


# ------------------------------------------------------------------ Drawing
func _on_draw() -> void:
	if not _open or inventory == null:
		return
	var v := _view
	var font: Font = UiFont.regular()
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0.0, 0.0, 0.0, 0.72))
	var ps := _panel_size()
	v.draw_rect(Rect2(_origin, ps), Color(0.06, 0.06, 0.08, 0.97))
	v.draw_rect(Rect2(_origin, ps), accent.darkened(0.3), false, 1.0)
	v.draw_string(UiFont.bold(), _origin + Vector2(8.0, 10.0), "INVENTORY", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1.0, 0.85, 0.4))
	v.draw_string(font, _origin + Vector2(0.0, 10.0), "Scrap %d    Bag %dx%d" % [inventory.count_of("scrap"), inventory.cols, inventory.rows],
			HORIZONTAL_ALIGNMENT_RIGHT, ps.x - 8.0, 6, Color(0.55, 0.75, 0.9))
	for i in 4:
		_draw_slot(i, font)
	_draw_grid(font)
	_draw_info(font)


func _draw_slot(i: int, font: Font) -> void:
	var v := _view
	var r := _slot_rect(i)
	var sname: String = Inventory.SLOT_NAMES[i]
	var hot := _zone == "equip" and _slot == i
	var fill := Color(0.12, 0.12, 0.15)
	if hot and not _held.is_empty():
		fill = Color(0.12, 0.35, 0.15) if ItemDB.slot_of(str(_held["id"])) == sname else Color(0.4, 0.1, 0.1)
	v.draw_rect(r, fill)
	v.draw_rect(r, Color(1.0, 0.85, 0.4) if hot else Color(0.3, 0.3, 0.35), false, 1.0)
	v.draw_string(font, r.position + Vector2(3.0, 6.0), ItemDB.SLOT_LABELS[sname].to_upper(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.55, 0.55, 0.6))
	var id := inventory.equipped_id(sname)
	if id != "":
		var c := ItemDB.color_of(id)
		v.draw_rect(Rect2(r.position + Vector2(3.0, 9.0), Vector2(10.0, 10.0)), c)
		v.draw_string(font, r.position + Vector2(16.0, 17.0), _fit(ItemDB.display_name(id), r.size.x - 18.0, 6),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color.WHITE)


func _draw_grid(font: Font) -> void:
	var v := _view
	var gp := _grid_pos()
	for y in Inventory.MAX_ROWS:
		for x in Inventory.MAX_COLS:
			var active := x < inventory.cols and y < inventory.rows
			var r := Rect2(gp + Vector2(x, y) * cell_px + Vector2.ONE * 0.5, Vector2.ONE * (cell_px - 1.0))
			v.draw_rect(r, Color(0.13, 0.13, 0.16) if active else Color(0.045, 0.045, 0.055))
	for e in inventory.slots:
		_draw_item(_entry_rect(e), str(e["id"]), int(e["count"]), font, 1.0)
	if _zone == "grid" and _held.is_empty():
		# The cursor outlines the whole item under it, or the single empty tile.
		var under := inventory.entry_at(_cell.x, _cell.y)
		var cr := Rect2(gp + Vector2(_cell) * cell_px, Vector2.ONE * cell_px)
		if not under.is_empty():
			cr = _entry_rect(under)
		v.draw_rect(cr, Color(1.0, 0.85, 0.4), false, 1.0)
	if not _held.is_empty() and _zone == "grid":
		var id: String = _held["id"]
		var rot: bool = _held["rot"]
		var a := _anchor_for(id, rot)
		var d := inventory.dims_of(id, rot)
		var ok := inventory.can_place(id, a.x, a.y, rot)
		if not ok:
			var over := inventory.overlapping(id, a.x, a.y, rot)
			ok = over.size() == 1
		var ghost := Rect2(gp + Vector2(a) * cell_px, Vector2(d) * cell_px)
		v.draw_rect(ghost, Color(0.2, 0.9, 0.3, 0.25) if ok else Color(0.95, 0.2, 0.2, 0.28))
		_draw_item(ghost, id, int(_held["count"]), font, 0.85)


func _draw_item(r: Rect2, id: String, count: int, font: Font, alpha: float) -> void:
	var v := _view
	var c := ItemDB.color_of(id)
	var ri := Rect2(r.position + Vector2.ONE * 1.0, r.size - Vector2.ONE * 2.0)
	v.draw_rect(ri, Color(c.r * 0.35, c.g * 0.35, c.b * 0.35, alpha))
	v.draw_rect(ri, Color(c.r, c.g, c.b, alpha), false, 1.0)
	var tex := ItemDB.icon_of(id)
	if tex != null:
		_draw_icon(tex, ri, alpha)
	else:
		v.draw_string(font, r.position + Vector2(3.0, 8.0), _fit(ItemDB.display_name(id), r.size.x - 4.0, 6),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1, 1, 1, alpha))
	if count > 1:
		v.draw_string(font, Vector2(r.position.x, r.end.y - 3.0), str(count),
				HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 3.0, 6, Color(1.0, 1.0, 0.6, alpha))


## Draws an item sprite fitted into a rect, turned 90 degrees when that fits the shape better
## (a horizontal weapon sprite in a tall 1x3 bag spot).
func _draw_icon(tex: Texture2D, ri: Rect2, alpha: float) -> void:
	var v := _view
	var ts := tex.get_size()
	var turn := ri.size.x != ri.size.y and ts.x != ts.y and (ri.size.y > ri.size.x) != (ts.y > ts.x)
	var shown := Vector2(ts.y, ts.x) if turn else ts
	var avail := ri.size - Vector2.ONE * 2.0
	var k := minf(avail.x / shown.x, avail.y / shown.y)
	var center := ri.position + ri.size * 0.5
	var tint := Color(1, 1, 1, alpha)
	if turn:
		v.draw_set_transform(center, PI / 2.0, Vector2.ONE)
		v.draw_texture_rect(tex, Rect2(-ts * k * 0.5, ts * k), false, tint)
		v.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		v.draw_texture_rect(tex, Rect2(center - shown * k * 0.5, shown * k), false, tint)


func _draw_info(font: Font) -> void:
	var v := _view
	var ir := _info_rect()
	v.draw_rect(ir, Color(0.09, 0.09, 0.11))
	v.draw_rect(ir, Color(0.3, 0.3, 0.35), false, 1.0)
	var id := ""
	if not _held.is_empty():
		id = str(_held["id"])
	elif _zone == "grid":
		var e := inventory.entry_at(_cell.x, _cell.y)
		if not e.is_empty():
			id = str(e["id"])
	else:
		id = inventory.equipped_id(Inventory.SLOT_NAMES[_slot])
	if id != "":
		v.draw_string(font, ir.position + Vector2(4.0, 8.0), ItemDB.display_name(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color.WHITE)
		var lines := ItemDB.describe(id)
		v.draw_multiline_string(font, ir.position + Vector2(4.0, 15.0), "\n".join(lines),
				HORIZONTAL_ALIGNMENT_LEFT, ir.size.x - 8.0, 6, 4, Color(0.75, 0.75, 0.78))
	else:
		v.draw_string(font, ir.position + Vector2(4.0, 10.0),
				"Click or A: pick up / put down    R or Y: rotate    Q or X: equip / use",
				HORIZONTAL_ALIGNMENT_LEFT, ir.size.x - 8.0, 5, Color(0.5, 0.5, 0.55))
		v.draw_string(font, ir.position + Vector2(4.0, 18.0),
				"Del or RB: drop    Tab, Esc or B: close",
				HORIZONTAL_ALIGNMENT_LEFT, ir.size.x - 8.0, 5, Color(0.5, 0.5, 0.55))
	if _msg_left > 0.0:
		v.draw_string(font, ir.position + Vector2(0.0, ir.size.y + 8.0), _msg,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1.0, 0.5, 0.4))


func _fit(text: String, max_w: float, size: int) -> String:
	var font: Font = UiFont.regular()
	while text.length() > 1 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
		text = text.substr(0, text.length() - 1)
	return text
