extends Node
## Global economy, HQ Tier / Commander cap rules, Day/Night state, and Commander roster.

signal resources_changed()
signal day_night_changed(day_number: int, time_of_day: float, is_night: bool)
signal hq_tier_changed(new_tier: int)
signal commander_selected_for_start(commander_id: String)
signal selection_changed(selected_entities: Array)

# World & Economy
var world_seed: int = 20261230
var wood: int = 350
var scrap: int = 250
var food: int = 180
var supply_used: int = 5
var supply_max: int = 18

# Base progression: Tier 1 = 1 Commander, Tier 2 = 2 Commanders, Tier 3+ = UNLIMITED (-1)
var hq_tier: int = 1
var recruited_commanders: int = 0
var starting_commander_id: String = ""

# Day/Night Cycle (24-hour clock; night = 19:00..05:30)
var day_number: int = 1
var time_of_day: float = 9.0 # Starts at 09:00 AM bright sunlit morning
var day_length_seconds: float = 240.0 # 4 minutes per full 24h cycle
var time_paused: bool = false
var is_night: bool = false

# Live selection tracking
var selected_entities: Array = []

# Locked 5 Commander Classes (6 model variants including Vanguard Sword & Chainsword)
const COMMANDER_DEFS: Array[Dictionary] = [
	{
		"id": "vanguard_sword",
		"name": "Vanguard (Power Sword)",
		"role": "Frontline Tank & Leader",
		"model_id": "cmd_vanguard",
		"portrait_id": "portrait_cmd_vanguard",
		"max_hp": 520,
		"damage": 38,
		"move_speed": 6.4,
		"attack_range": 2.6,
		"abilities": ["Rally Aura", "Shockwave Slam", "Hold the Line"],
		"summary": "Power-armored bastion with Storm Shield and Power Sword. Leads frontline holds and bolsters nearby troops."
	},
	{
		"id": "vanguard_chainsword",
		"name": "Vanguard (Chainsword)",
		"role": "Assault Breaker & Leader",
		"model_id": "cmd_vanguard_chainsword",
		"portrait_id": "portrait_cmd_vanguard_chainsword",
		"max_hp": 490,
		"damage": 44,
		"move_speed": 6.6,
		"attack_range": 2.6,
		"abilities": ["Rally Aura", "Rending Cleave", "Hold the Line"],
		"summary": "Aggressive Vanguard variant wielding a roaring toothed Chainsword that shreds heavy zombie packs."
	},
	{
		"id": "engineer",
		"name": "Field Engineer",
		"role": "Fortification & Turret Tech",
		"model_id": "cmd_engineer",
		"portrait_id": "portrait_cmd_engineer",
		"max_hp": 360,
		"damage": 30,
		"move_speed": 6.2,
		"attack_range": 10.5,
		"abilities": ["Deploy Auto-Turret", "Rapid Field Repair", "Shock Trap"],
		"summary": "Crimson-robed tech specialist with Cog-Axe Staff and Servo-Skull. Deploys automated turrets and repairs walls mid-siege."
	},
	{
		"id": "medic",
		"name": "Combat Medic",
		"role": "Squad Support & Orb Drones",
		"model_id": "cmd_medic",
		"portrait_id": "portrait_cmd_medic",
		"max_hp": 380,
		"damage": 24,
		"move_speed": 6.8,
		"attack_range": 9.5,
		"abilities": ["Healing Pulse", "Adrenaline Stim", "Orb Drone Shield"],
		"summary": "Exo-armored field medic flanked by hovering Orb Drones. Keeps exploring squads alive far from base."
	},
	{
		"id": "sharpshooter",
		"name": "Sharpshooter",
		"role": "Recon Officer & Dual Pistols",
		"model_id": "cmd_sharpshooter",
		"portrait_id": "portrait_cmd_sharpshooter",
		"max_hp": 340,
		"damage": 42,
		"move_speed": 7.4,
		"attack_range": 14.0,
		"abilities": ["Piercing Shot", "Signal Flare", "Rapid Volley"],
		"summary": "High-mobility dual-pistol recon officer. Illuminates dark night zones with flares and snipes dangerous elites."
	},
	{
		"id": "forger",
		"name": "Forger",
		"role": "Master Blacksmith & Bruiser",
		"model_id": "cmd_forger",
		"portrait_id": "portrait_cmd_forger",
		"max_hp": 500,
		"damage": 46,
		"move_speed": 6.1,
		"attack_range": 2.8,
		"abilities": ["Forge Hammer Slam", "Masterwork Temper", "Deploy Molten Anvil"],
		"summary": "Tall horned-helm scrap-smith wielding a molten Forge-Hammer. Drops a blazing Anvil that lights the night and buffs troops."
	},
]


func get_commander_def(commander_id: String) -> Dictionary:
	for def in COMMANDER_DEFS:
		if def["id"] == commander_id:
			return def
	return COMMANDER_DEFS[0]


func get_commander_limit() -> int:
	if hq_tier <= 1:
		return 1
	if hq_tier == 2:
		return 2
	return -1 # Unlimited Commanders once HQ reaches Tier 3!


func can_recruit_commander() -> bool:
	var lim := get_commander_limit()
	return lim < 0 or recruited_commanders < lim


func get_commander_limit_label() -> String:
	var lim := get_commander_limit()
	if lim < 0:
		return "%d / ∞" % recruited_commanders
	return "%d / %d" % [recruited_commanders, lim]


func add_resources(d_wood: int, d_scrap: int, d_food: int) -> void:
	wood = maxi(0, wood + d_wood)
	scrap = maxi(0, scrap + d_scrap)
	food = maxi(0, food + d_food)
	resources_changed.emit()


func set_hq_tier(tier: int) -> void:
	hq_tier = clampi(tier, 1, 3)
	hq_tier_changed.emit(hq_tier)
	resources_changed.emit()


func set_selection(entities: Array) -> void:
	selected_entities = entities
	selection_changed.emit(selected_entities)


func set_time_state(day: int, hour: float) -> void:
	day_number = day
	time_of_day = fposmod(hour, 24.0)
	is_night = time_of_day >= 19.0 or time_of_day < 5.5
	day_night_changed.emit(day_number, time_of_day, is_night)


func get_formatted_clock() -> String:
	var h := int(floor(time_of_day)) % 24
	var m := int(floor((time_of_day - floor(time_of_day)) * 60.0)) % 60
	return "%02d:%02d" % [h, m]


func get_phase_label() -> String:
	if time_of_day >= 5.5 and time_of_day < 8.0:
		return "DAWN"
	if time_of_day >= 8.0 and time_of_day < 17.0:
		return "DAY — EXPLORE & BUILD"
	if time_of_day >= 17.0 and time_of_day < 19.0:
		return "DUSK — PREPARE DEFENSES"
	return "NIGHT — DEADLY HORDE"
