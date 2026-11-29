class_name ItemDB
extends RefCounted
## Item definitions (sizes, stats and descriptions are placeholders, not in the GDD).
##   w, h   = size in bag tiles (the item can be rotated with R in the inventory)
##   stack  = max units per tile group
##   slot   = equipment slot ("weapon", "armor", "head", "accessory") or missing
##   stats  = effects while equipped (see Player / Inventory.equip_sum and equip_mult)

const SLOT_LABELS := {"weapon": "Weapon", "armor": "Armor", "head": "Head", "accessory": "Accessory"}

const ITEMS := {
	# --- bag items ---
	"scrap": {"name": "Scrap", "stack": 10, "w": 1, "h": 1, "color": Color(0.55, 0.75, 0.9),
		"desc": "Salvaged electronics. Barter currency."},
	"bandage": {"name": "Bandage", "stack": 3, "w": 1, "h": 1, "color": Color(0.95, 0.95, 0.95),
		"desc": "Hold H to apply. Restores health."},
	"wrench_part": {"name": "Wrench Part", "stack": 5, "w": 1, "h": 2, "color": Color(0.9, 0.55, 0.2),
		"desc": "Spare parts for the wrench."},
	"keycard_1": {"name": "Keycard Lv1", "stack": 1, "w": 2, "h": 1, "color": Color(0.3, 0.85, 0.4),
		"desc": "Opens Level 1 security doors."},
	"keycard_2": {"name": "Keycard Lv2", "stack": 1, "w": 2, "h": 1, "color": Color(0.9, 0.8, 0.2),
		"desc": "Opens Level 2 security doors and the elevator."},
	"battery": {"name": "Battery", "stack": 3, "w": 1, "h": 2, "color": Color(0.3, 0.95, 0.85),
		"desc": "Press R to swap it into the flashlight."},
	# --- buff items (use them in the inventory with Q / X; see BuffDB) ---
	"energy_drink": {"name": "Energy Drink", "stack": 3, "w": 1, "h": 2, "color": Color(0.95, 0.85, 0.2), "use": "energy_drink",
		"desc": "A can of caffeine and sugar."},
	"painkillers": {"name": "Painkillers", "stack": 3, "w": 1, "h": 1, "color": Color(0.9, 0.9, 0.95), "use": "painkillers",
		"desc": "Numbs the pain. For a while."},
	"antiviral_booster": {"name": "Antiviral Booster", "stack": 2, "w": 1, "h": 1, "color": Color(0.45, 0.9, 0.55), "use": "antiviral_booster",
		"desc": "An emergency injector from the medical wing."},
	"focus_pill": {"name": "Focus Pill", "stack": 3, "w": 1, "h": 1, "color": Color(0.55, 0.65, 0.95), "use": "focus_pill",
		"desc": "Sharpens the senses and slows the legs."},
	"latex_gloves": {"name": "Latex Gloves", "stack": 3, "w": 1, "h": 1, "color": Color(0.9, 0.75, 0.6), "use": "latex_gloves",
		"desc": "Quick, quiet hands for searching."},
	"grip_tape": {"name": "Grip Tape", "stack": 3, "w": 1, "h": 1, "color": Color(0.85, 0.5, 0.25), "use": "grip_tape",
		"desc": "Wrapped around the handle for a harder swing."},
	"adrenaline_shot": {"name": "Adrenaline Shot", "stack": 2, "w": 1, "h": 1, "color": Color(0.95, 0.3, 0.35), "use": "adrenaline_shot",
		"desc": "One last burst, and a heavy price."},
	"power_cell": {"name": "Power Cell Overclock", "stack": 2, "w": 1, "h": 2, "color": Color(0.3, 0.95, 0.85), "use": "power_cell",
		"desc": "Pushes the flashlight past its limits."},
	"chem_light": {"name": "Chem Light", "stack": 3, "w": 1, "h": 2, "color": Color(0.5, 1.0, 0.6), "use": "chem_light",
		"desc": "Crack it and it glows green."},
	# --- weapons ---
	"wrench": {"name": "Pipe Wrench", "stack": 1, "w": 1, "h": 3, "slot": "weapon", "color": Color(0.8, 0.22, 0.15),
		"desc": "Heavy and reliable. Takes upgrades from the trader.", "stats": {}},
	"fire_axe": {"name": "Fire Axe", "stack": 1, "w": 1, "h": 4, "slot": "weapon", "color": Color(0.85, 0.4, 0.2),
		"desc": "Hits hard and staggers longer, but tires you and is loud.",
		"stats": {"damage": 40.0, "stagger": 1.6, "stamina_cost": 40.0, "noise_mult": 1.3}},
	# --- armor ---
	"work_vest": {"name": "Work Vest", "stack": 1, "w": 2, "h": 2, "slot": "armor", "color": Color(0.9, 0.6, 0.15),
		"desc": "A hi-vis vest with padding.", "stats": {"damage_reduction": 0.15}},
	"security_vest": {"name": "Security Vest", "stack": 1, "w": 2, "h": 3, "slot": "armor", "color": Color(0.3, 0.4, 0.55),
		"desc": "Heavy guard vest. Zombies hit softer.", "stats": {"damage_reduction": 0.30}},
	# --- head ---
	"hard_hat": {"name": "Hard Hat", "stack": 1, "w": 2, "h": 1, "slot": "head", "color": Color(0.95, 0.8, 0.2),
		"desc": "Protects against bites and blows.", "stats": {"damage_reduction": 0.10}},
	"headlamp": {"name": "Headlamp", "stack": 1, "w": 1, "h": 1, "slot": "head", "color": Color(0.9, 0.9, 0.6),
		"desc": "Efficient LED. The flashlight battery lasts longer.", "stats": {"flashlight_drain_mult": 0.65}},
	# --- accessories ---
	"rubber_boots": {"name": "Rubber Boots", "stack": 1, "w": 2, "h": 2, "slot": "accessory", "color": Color(0.2, 0.2, 0.25),
		"desc": "Soft soles. Footsteps carry less far.", "stats": {"footstep_noise_mult": 0.6}},
	"first_aid_pouch": {"name": "First Aid Pouch", "stack": 1, "w": 1, "h": 1, "slot": "accessory", "color": Color(0.85, 0.25, 0.3),
		"desc": "Better supplies. Bandages heal more.", "stats": {"bandage_heal_mult": 1.3}},
}


## Every buff item (used for random loot).
const BUFF_ITEMS: Array[String] = ["energy_drink", "painkillers", "antiviral_booster", "focus_pill",
		"latex_gloves", "grip_tape", "adrenaline_shot", "power_cell", "chem_light"]


## The buff this item gives when used ("" for items that cannot be used from the bag).
static func use_of(id: String) -> String:
	return str(ITEMS.get(id, {}).get("use", ""))


static func has(id: String) -> bool:
	return ITEMS.has(id)


static func stack_size(id: String) -> int:
	return int(ITEMS.get(id, {}).get("stack", 1))


static func display_name(id: String) -> String:
	return str(ITEMS.get(id, {}).get("name", id))


static func color_of(id: String) -> Color:
	return ITEMS.get(id, {}).get("color", Color.MAGENTA)


## Size in bag tiles (width, height) before rotation.
static func size_of(id: String) -> Vector2i:
	var d: Dictionary = ITEMS.get(id, {})
	return Vector2i(int(d.get("w", 1)), int(d.get("h", 1)))


## "weapon" / "armor" / "head" / "accessory", or "" when the item cannot be equipped.
static func slot_of(id: String) -> String:
	return str(ITEMS.get(id, {}).get("slot", ""))


static func stats_of(id: String) -> Dictionary:
	return ITEMS.get(id, {}).get("stats", {})


## Text lines for the inventory info panel.
static func describe(id: String) -> Array[String]:
	var lines: Array[String] = []
	var d: Dictionary = ITEMS.get(id, {})
	if d.is_empty():
		return lines
	var desc := str(d.get("desc", ""))
	if desc != "":
		lines.append(desc)
	var use := use_of(id)
	if use != "":
		lines.append(BuffDB.summary_of(use))
		lines.append("[Q / X] Use")
	var slot := slot_of(id)
	if slot == "":
		return lines
	var st := stats_of(id)
	var parts: Array[String] = []
	if id == "wrench":
		parts.append("Accepts wrench upgrades")
	if st.has("damage"):
		parts.append("Damage %d" % int(st["damage"]))
	if st.has("stagger"):
		parts.append("Stagger %.1f s" % float(st["stagger"]))
	if st.has("stamina_cost"):
		parts.append("Stamina per swing %d" % int(st["stamina_cost"]))
	if st.has("noise_mult"):
		parts.append("Swing noise x%.1f" % float(st["noise_mult"]))
	if st.has("damage_reduction"):
		parts.append("%d%% less damage taken" % roundi(float(st["damage_reduction"]) * 100.0))
	if st.has("footstep_noise_mult"):
		parts.append("Footsteps %d%% quieter" % roundi((1.0 - float(st["footstep_noise_mult"])) * 100.0))
	if st.has("flashlight_drain_mult"):
		parts.append("Flashlight drains %d%% slower" % roundi((1.0 - float(st["flashlight_drain_mult"])) * 100.0))
	if st.has("bandage_heal_mult"):
		parts.append("Bandages heal %d%% more" % roundi((float(st["bandage_heal_mult"]) - 1.0) * 100.0))
	lines.append("[%s] %s" % [SLOT_LABELS.get(slot, slot), ", ".join(parts)])
	return lines
