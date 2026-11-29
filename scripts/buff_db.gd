class_name BuffDB
extends RefCounted
## Timed buffs from consumable items (every number is a placeholder, not in the GDD).
## stats are multipliers read through BuffManager.mult("<stat>"); a buff item has the same id as its buff.
##   then         = another buff that starts when this one ends (the crash)
##   end_damage   = HP lost when it ends (never kills)
##   cure_infection / refill_stamina = one-off effects when it is used
##   bad          = a penalty (shown in a duller color)

const BUFFS := {
	"energy_drink": {"name": "Energy Drink", "short": "EN", "duration": 45.0, "color": Color(0.95, 0.85, 0.2),
		"stats": {"stamina_regen_mult": 1.6}, "then": "energy_crash",
		"summary": "Stamina regenerates 60% faster for 45 s, then a crash slows it for 20 s."},
	"energy_crash": {"name": "Energy Crash", "short": "CR", "duration": 20.0, "color": Color(0.6, 0.35, 0.3), "bad": true,
		"stats": {"stamina_regen_mult": 0.7}, "summary": "Stamina regenerates 30% slower."},
	"painkillers": {"name": "Painkillers", "short": "PK", "duration": 40.0, "color": Color(0.9, 0.9, 0.95),
		"stats": {"damage_taken_mult": 0.65}, "end_damage": 8.0,
		"summary": "35% less damage for 40 s. When it wears off you lose 8 HP (never fatal)."},
	"antiviral_booster": {"name": "Antiviral Booster", "short": "AV", "duration": 90.0, "color": Color(0.45, 0.9, 0.55),
		"stats": {"infection_gain_mult": 0.0}, "cure_infection": 15.0,
		"summary": "Removes 15% infection. Bites cannot infect you for 90 s."},
	"focus_pill": {"name": "Focus Pill", "short": "FP", "duration": 45.0, "color": Color(0.55, 0.65, 0.95),
		"stats": {"detection_mult": 0.6, "sprint_speed_mult": 0.85},
		"summary": "Zombies notice you 40% slower for 45 s, but you sprint 15% slower."},
	"latex_gloves": {"name": "Latex Gloves", "short": "LG", "duration": 90.0, "color": Color(0.9, 0.75, 0.6),
		"stats": {"loot_time_mult": 0.6, "loot_noise_mult": 0.5},
		"summary": "Searching is 40% faster and 50% quieter for 90 s."},
	"grip_tape": {"name": "Grip Tape", "short": "GT", "duration": 60.0, "color": Color(0.85, 0.5, 0.25),
		"stats": {"stagger_mult": 1.4, "swing_recovery_mult": 0.75},
		"summary": "Weapon stagger lasts 40% longer and swing recovery is 25% faster for 60 s."},
	"adrenaline_shot": {"name": "Adrenaline Shot", "short": "AD", "duration": 15.0, "color": Color(0.95, 0.3, 0.35),
		"stats": {"swing_stamina_mult": 0.5}, "refill_stamina": true, "then": "adrenaline_crash",
		"summary": "Refills stamina and halves swing cost for 15 s. Then stamina cannot regenerate for 5 s."},
	"adrenaline_crash": {"name": "Adrenaline Crash", "short": "CR", "duration": 5.0, "color": Color(0.6, 0.35, 0.3), "bad": true,
		"stats": {"stamina_regen_mult": 0.0}, "summary": "Stamina cannot regenerate."},
	"power_cell": {"name": "Power Cell Overclock", "short": "PC", "duration": 60.0, "color": Color(0.3, 0.95, 0.85),
		"stats": {"flashlight_range_mult": 1.4, "flashlight_drain_mult": 2.0},
		"summary": "Flashlight beam is 40% longer for 60 s, but the battery drains twice as fast."},
	"chem_light": {"name": "Chem Light", "short": "CL", "duration": 120.0, "color": Color(0.5, 1.0, 0.6),
		"stats": {"glow": 1.0},
		"summary": "A green glow around Finn for 120 s, with no battery. Zombies can see a lit Finn from farther away."},
}


static func has(id: String) -> bool:
	return BUFFS.has(id)


static func summary_of(id: String) -> String:
	return str(BUFFS.get(id, {}).get("summary", ""))
