extends Node
## Global economy, HQ Tier / Commander cap rules, Day/Night state,
## 8-class human troop roster, and 6 Commander variants with active ability specs.

signal resources_changed()
signal day_night_changed(day_number: int, time_of_day: float, is_night: bool)
signal hq_tier_changed(new_tier: int)
signal commander_selected_for_start(commander_id: String)
signal selection_changed(selected_entities: Array)
signal status_message(text: String, color: Color)

# World & Economy
var world_seed: int = 20261230
var wood: int = 420
var scrap: int = 340
var food: int = 260
var supply_used: int = 5
var supply_max: int = 20

# Base progression: Tier 1 = 1 Commander, Tier 2 = 2 Commanders, Tier 3+ = UNLIMITED (-1)
var hq_tier: int = 1
var recruited_commanders: int = 0
var starting_commander_id: String = ""

# Day/Night Cycle (24-hour clock; night = 19:00..05:30)
var day_number: int = 1
var time_of_day: float = 9.0 # Starts at 09:00 AM bright sunlit morning
var day_length_seconds: float = 240.0
var time_paused: bool = false
var is_night: bool = false

# Live selection & survival tracking
var selected_entities: Array = []
var zombies_slain: int = 0
var nights_survived: int = 0
var is_game_over: bool = false
var victory_reached: bool = false
var active_boss: Node = null

const HQ_UPGRADE_COSTS: Dictionary = {
	2: {"wood": 180, "scrap": 160, "food": 60, "supply_bonus": 14},
	3: {"wood": 260, "scrap": 240, "food": 120, "supply_bonus": 22},
}

const COMMANDER_RECRUIT_COST: Dictionary = {
	"wood": 90, "scrap": 110, "food": 80, "supply": 2
}

const JEEP_BUILD_COST: Dictionary = {
	"wood": 70, "scrap": 110, "food": 0, "supply": 2
}

# Complete Freeform Base Building & Auto-Connecting Modular Fortification Catalog (Milestone 3)
const BUILD_DEFS: Array[Dictionary] = [
	# --- Economy & Outposts ---
	{
		"id": "hq_outpost", "name": "Expansion HQ", "category": "economy", "kind": "building",
		"model_id": "hq_fire_station", "portrait_id": "portrait_hq", "tier_req": 1,
		"cost": {"wood": 220, "scrap": 180, "food": 0}, "max_hp": 1400, "supply_bonus": 10,
		"is_hq": true, "grid_span": Vector2i(2, 2), "desc": "New base drop-off & rally outpost (+10 Supply)"
	},
	{
		"id": "shelter", "name": "Supply Shelter", "category": "economy", "kind": "building",
		"model_id": "shelter_apartment", "portrait_id": "portrait_shelter", "tier_req": 1,
		"cost": {"wood": 75, "scrap": 45, "food": 0}, "max_hp": 520, "supply_bonus": 12,
		"grid_span": Vector2i(2, 2), "desc": "Apartment shelter (+12 Supply cap)"
	},
	{
		"id": "farm_chicken", "name": "Chicken Coop", "category": "economy", "kind": "building",
		"model_id": "farm_chicken_coop", "portrait_id": "portrait_farm_chicken", "tier_req": 1,
		"cost": {"wood": 65, "scrap": 20, "food": 0}, "max_hp": 380, "food_rate": 8,
		"grid_span": Vector2i(2, 2), "desc": "Livestock food farm (+8 Food / 4s)"
	},
	{
		"id": "farm_pig", "name": "Pig Pen", "category": "economy", "kind": "building",
		"model_id": "farm_pig_pen", "portrait_id": "portrait_farm_pig", "tier_req": 1,
		"cost": {"wood": 95, "scrap": 45, "food": 0}, "max_hp": 440, "food_rate": 14,
		"grid_span": Vector2i(2, 2), "desc": "Hearty food farm (+14 Food / 4s)"
	},
	{
		"id": "farm_cattle", "name": "Cattle Ranch", "category": "economy", "kind": "building",
		"model_id": "farm_cattle_ranch", "portrait_id": "portrait_farm_cattle", "tier_req": 2,
		"cost": {"wood": 140, "scrap": 80, "food": 0}, "max_hp": 540, "food_rate": 24,
		"grid_span": Vector2i(2, 2), "desc": "Large cattle ranch (+24 Food / 4s, T2)"
	},
	{
		"id": "scrap_foundry", "name": "Scrap Foundry", "category": "economy", "kind": "building",
		"model_id": "scrap_foundry", "portrait_id": "portrait_armory", "tier_req": 1,
		"cost": {"wood": 80, "scrap": 60, "food": 0}, "max_hp": 560, "scrap_rate": 12,
		"grid_span": Vector2i(2, 2), "desc": "Refines urban scrap (+12 Scrap / 4s)"
	},
	{
		"id": "med_clinic", "name": "Med Clinic Tent", "category": "economy", "kind": "building",
		"model_id": "med_clinic_tent", "portrait_id": "portrait_char_field_medic", "tier_req": 1,
		"cost": {"wood": 70, "scrap": 55, "food": 30}, "max_hp": 420, "heal_aura": 22,
		"grid_span": Vector2i(2, 2), "desc": "Passively heals nearby troops & Commanders"
	},
	{
		"id": "greenhouse", "name": "Greenhouse", "category": "economy", "kind": "building",
		"model_id": "rooftop_greenhouse", "portrait_id": "portrait_shelter", "tier_req": 1,
		"cost": {"wood": 85, "scrap": 65, "food": 0}, "max_hp": 400, "food_rate": 10, "supply_bonus": 4,
		"grid_span": Vector2i(2, 2), "desc": "Hydroponics (+10 Food / 4s & +4 Supply)"
	},
	{
		"id": "burn_barrel", "name": "Night Burn Barrel", "category": "economy", "kind": "building",
		"model_id": "prop_burn_barrel", "portrait_id": "portrait_wall_wood", "tier_req": 1,
		"cost": {"wood": 15, "scrap": 10, "food": 0}, "max_hp": 140, "is_light": true,
		"grid_span": Vector2i(1, 1), "desc": "Warm firelight pushing back pitch-dark nights"
	},

	# --- Tier 1 Wooden Fortifications (4.0m Auto-Snap!) ---
	{
		"id": "wall_wood", "name": "Wood Palisade", "category": "fort_t1", "kind": "wall", "wall_tier": 1,
		"model_id": "wall_wood_straight", "portrait_id": "portrait_wall_wood", "tier_req": 1,
		"cost": {"wood": 18, "scrap": 0, "food": 0}, "max_hp": 340, "draggable": true,
		"grid_span": Vector2i(1, 1), "desc": "Drag-to-build auto-connecting T1 wood wall"
	},
	{
		"id": "gate_wood", "name": "Wood Fort Gate", "category": "fort_t1", "kind": "gate", "wall_tier": 1,
		"model_id": "wall_wood_gate_frame", "portrait_id": "portrait_gate_wood", "tier_req": 1,
		"cost": {"wood": 55, "scrap": 15, "food": 0}, "max_hp": 520,
		"grid_span": Vector2i(2, 1), "desc": "8m hinged wooden fort gate ([R] rotate, [G] toggle)"
	},
	{
		"id": "tower_wood", "name": "Wood Watchtower", "category": "fort_t1", "kind": "tower", "wall_tier": 1,
		"model_id": "tower_wood_watchtower", "portrait_id": "portrait_watchtower_wood", "tier_req": 1,
		"cost": {"wood": 75, "scrap": 30, "food": 0}, "max_hp": 480, "tower_dmg": 26, "tower_range": 19.0, "tower_cd": 0.95,
		"grid_span": Vector2i(1, 1), "desc": "Auto-firing T1 tower + night spotlight"
	},
	{
		"id": "spikes_wood", "name": "Wood Spikes", "category": "fort_t1", "kind": "trap", "wall_tier": 1,
		"model_id": "fort_wood_spikes", "portrait_id": "portrait_spikes", "tier_req": 1,
		"cost": {"wood": 20, "scrap": 0, "food": 0}, "max_hp": 220, "trap_dmg": 18, "trap_slow": 0.65, "draggable": true,
		"grid_span": Vector2i(1, 1), "desc": "Drag-to-place sharp stakes damaging zombies"
	},

	# --- Tier 2 Reinforced Concrete & Steel Fortifications (HQ Tier 2+) ---
	{
		"id": "wall_concrete", "name": "Concrete Wall", "category": "fort_t2", "kind": "wall", "wall_tier": 2,
		"model_id": "barricade_wall_straight", "portrait_id": "portrait_wall_concrete", "tier_req": 2,
		"cost": {"wood": 15, "scrap": 32, "food": 0}, "max_hp": 720, "draggable": true,
		"grid_span": Vector2i(1, 1), "desc": "Drag-to-build heavy T2 concrete auto-wall"
	},
	{
		"id": "wall_rampart", "name": "Firing Rampart", "category": "fort_t2", "kind": "building", "wall_tier": 2,
		"model_id": "barricade_wall_rampart", "portrait_id": "portrait_wall_concrete", "tier_req": 2,
		"cost": {"wood": 25, "scrap": 45, "food": 0}, "max_hp": 760,
		"grid_span": Vector2i(1, 1), "desc": "Sandbag firing rampart snapping to T2 walls"
	},
	{
		"id": "gate_concrete", "name": "Armored Gate", "category": "fort_t2", "kind": "gate", "wall_tier": 2,
		"model_id": "barricade_gate_closed", "portrait_id": "portrait_gate", "tier_req": 2,
		"cost": {"wood": 30, "scrap": 85, "food": 0}, "max_hp": 1050,
		"grid_span": Vector2i(2, 1), "desc": "8m armored sliding steel gate ([R] rotate, [G] toggle)"
	},
	{
		"id": "tower_spotlight", "name": "Spotlight Tower", "category": "fort_t2", "kind": "tower", "wall_tier": 2,
		"model_id": "watchtower_spotlight", "portrait_id": "portrait_watchtower", "tier_req": 2,
		"cost": {"wood": 50, "scrap": 105, "food": 0}, "max_hp": 780, "tower_dmg": 42, "tower_range": 23.0, "tower_cd": 0.72,
		"grid_span": Vector2i(1, 1), "desc": "Heavy twin-tracer guard tower + bright spotlight"
	},
	{
		"id": "barbed_wire", "name": "Barbed Wire", "category": "fort_t2", "kind": "trap", "wall_tier": 2,
		"model_id": "fort_barbed_wire", "portrait_id": "portrait_barbed_wire", "tier_req": 2,
		"cost": {"wood": 5, "scrap": 28, "food": 0}, "max_hp": 320, "trap_dmg": 14, "trap_slow": 0.42, "draggable": true,
		"grid_span": Vector2i(1, 1), "desc": "Drag-to-place razor wire slowing hordes by 58%"
	},
]

# Full 8 Human Troop Classes (Milestone 2)
const TROOP_DEFS: Array[Dictionary] = [
	{
		"id": "worker",
		"name": "Scavenger Worker",
		"short_name": "Worker",
		"role": "Harvester & Builder",
		"model_id": "char_scavenger_worker",
		"portrait_id": "portrait_worker",
		"tier_req": 1,
		"cost": {"wood": 35, "scrap": 10, "food": 20, "supply": 1},
		"max_hp": 110, "damage": 9, "move_speed": 5.5, "attack_range": 2.0, "attack_cd": 1.1,
	},
	{
		"id": "melee_machete",
		"name": "Machete Brawler",
		"short_name": "Brawler",
		"role": "Frontline Melee",
		"model_id": "char_melee_machete",
		"portrait_id": "portrait_char_melee_machete",
		"tier_req": 1,
		"cost": {"wood": 25, "scrap": 20, "food": 30, "supply": 1},
		"max_hp": 210, "damage": 26, "move_speed": 6.1, "attack_range": 2.3, "attack_cd": 0.9,
	},
	{
		"id": "scout",
		"name": "Survivor Scout",
		"short_name": "Scout",
		"role": "Fast Carbine Recon",
		"model_id": "char_survivor_scout",
		"portrait_id": "portrait_ranged",
		"tier_req": 1,
		"cost": {"wood": 25, "scrap": 30, "food": 30, "supply": 1},
		"max_hp": 140, "damage": 16, "move_speed": 6.9, "attack_range": 10.0, "attack_cd": 0.85,
	},
	{
		"id": "wall_guard",
		"name": "Wall Guard",
		"short_name": "Guard",
		"role": "Armored Rifleman",
		"model_id": "char_wall_guard",
		"portrait_id": "portrait_melee",
		"tier_req": 1,
		"cost": {"wood": 30, "scrap": 45, "food": 35, "supply": 1},
		"max_hp": 185, "damage": 21, "move_speed": 5.6, "attack_range": 11.0, "attack_cd": 0.95,
	},
	{
		"id": "field_medic",
		"name": "Field Medic",
		"short_name": "Medic",
		"role": "Squad Auto-Healer",
		"model_id": "char_field_medic",
		"portrait_id": "portrait_char_field_medic",
		"tier_req": 1,
		"cost": {"wood": 25, "scrap": 35, "food": 40, "supply": 1},
		"max_hp": 145, "damage": 11, "move_speed": 5.9, "attack_range": 8.0, "attack_cd": 1.15,
		"healer": true, "heal_amount": 18, "heal_range": 8.5,
	},
	{
		"id": "grenadier",
		"name": "Grenadier",
		"short_name": "Grenadier",
		"role": "40mm Splash Demolition",
		"model_id": "char_grenadier",
		"portrait_id": "portrait_char_grenadier",
		"tier_req": 2,
		"cost": {"wood": 35, "scrap": 60, "food": 45, "supply": 2},
		"max_hp": 175, "damage": 38, "move_speed": 5.4, "attack_range": 12.0, "attack_cd": 1.6,
		"splash_radius": 3.8,
	},
	{
		"id": "sniper",
		"name": "Ghillie Sniper",
		"short_name": "Sniper",
		"role": "Long-Range Precision",
		"model_id": "char_sniper",
		"portrait_id": "portrait_char_sniper",
		"tier_req": 2,
		"cost": {"wood": 40, "scrap": 65, "food": 45, "supply": 2},
		"max_hp": 130, "damage": 62, "move_speed": 5.8, "attack_range": 19.5, "attack_cd": 1.85,
	},
	{
		"id": "flamethrower",
		"name": "Pyro Flamer",
		"short_name": "Flamer",
		"role": "Close-Range Horde Clear",
		"model_id": "char_flamethrower",
		"portrait_id": "portrait_char_flamethrower",
		"tier_req": 2,
		"cost": {"wood": 40, "scrap": 70, "food": 50, "supply": 2},
		"max_hp": 220, "damage": 28, "move_speed": 5.5, "attack_range": 6.8, "attack_cd": 0.75,
		"splash_radius": 3.4, "is_flame": true,
	},
]

# Locked 5 Commander Classes (6 model variants including Vanguard Sword & Chainsword)
const COMMANDER_DEFS: Array[Dictionary] = [
	{
		"id": "vanguard_sword",
		"name": "Vanguard (Power Sword)",
		"short_name": "Vanguard",
		"role": "Frontline Tank & Leader",
		"model_id": "cmd_vanguard",
		"portrait_id": "portrait_cmd_vanguard",
		"max_hp": 540,
		"damage": 40,
		"move_speed": 6.5,
		"attack_range": 2.8,
		"attack_cd": 0.85,
		"abilities": ["Rally Aura", "Shockwave Slam", "Hold the Line"],
		"ability_specs": [
			{"id": "rally_aura", "name": "Rally Aura", "cd": 14.0, "desc": "+35% DMG & +25% Speed to nearby allies (10s)"},
			{"id": "shockwave_slam", "name": "Shockwave Slam", "cd": 10.0, "desc": "85 AoE damage + knockback in 6.5m radius"},
			{"id": "hold_the_line", "name": "Hold the Line", "cd": 16.0, "desc": "Restore 180 HP & fortify armor for 8s"},
		],
		"summary": "Power-armored bastion with Storm Shield and Power Sword. Leads frontline holds and bolsters nearby troops."
	},
	{
		"id": "vanguard_chainsword",
		"name": "Vanguard (Chainsword)",
		"short_name": "Vanguard CS",
		"role": "Assault Breaker & Leader",
		"model_id": "cmd_vanguard_chainsword",
		"portrait_id": "portrait_cmd_vanguard_chainsword",
		"max_hp": 510,
		"damage": 48,
		"move_speed": 6.7,
		"attack_range": 2.8,
		"attack_cd": 0.8,
		"abilities": ["Rally Aura", "Rending Cleave", "Hold the Line"],
		"ability_specs": [
			{"id": "rally_aura", "name": "Rally Aura", "cd": 14.0, "desc": "+35% DMG & +25% Speed to nearby allies (10s)"},
			{"id": "rending_cleave", "name": "Rending Cleave", "cd": 9.0, "desc": "110 AoE chainsword shred in 5.8m radius"},
			{"id": "hold_the_line", "name": "Hold the Line", "cd": 16.0, "desc": "Restore 180 HP & fortify armor for 8s"},
		],
		"summary": "Aggressive Vanguard variant wielding a roaring toothed Chainsword that shreds heavy zombie packs."
	},
	{
		"id": "engineer",
		"name": "Field Engineer",
		"short_name": "Engineer",
		"role": "Fortification & Turret Tech",
		"model_id": "cmd_engineer",
		"portrait_id": "portrait_cmd_engineer",
		"max_hp": 380,
		"damage": 32,
		"move_speed": 6.3,
		"attack_range": 11.0,
		"attack_cd": 0.95,
		"abilities": ["Deploy Auto-Turret", "Rapid Field Repair", "Shock Trap"],
		"ability_specs": [
			{"id": "deploy_turret", "name": "Auto-Turret", "cd": 18.0, "desc": "Deploy armored twin-barrel Auto-Turret (45s)"},
			{"id": "field_repair", "name": "Field Repair", "cd": 12.0, "desc": "Repair nearby Jeeps, Turrets & allies (+160 HP)"},
			{"id": "shock_trap", "name": "Shock Pulse", "cd": 10.0, "desc": "75 AoE electric burst slowing zombies"},
		],
		"summary": "Crimson-robed tech specialist with Cog-Axe Staff and Servo-Skull. Deploys automated turrets and repairs mid-siege."
	},
	{
		"id": "medic",
		"name": "Combat Medic",
		"short_name": "Medic Cmd",
		"role": "Squad Support & Orb Drones",
		"model_id": "cmd_medic",
		"portrait_id": "portrait_cmd_medic",
		"max_hp": 400,
		"damage": 26,
		"move_speed": 6.8,
		"attack_range": 10.0,
		"attack_cd": 0.95,
		"abilities": ["Healing Pulse", "Deploy Orb Drone", "Adrenaline Stim"],
		"ability_specs": [
			{"id": "healing_pulse", "name": "Healing Pulse", "cd": 10.0, "desc": "Heal all allies within 10m for +140 HP"},
			{"id": "deploy_drone", "name": "Orb Drone", "cd": 18.0, "desc": "Deploy hovering Medic Orb Drone (45s heal aura)"},
			{"id": "adrenaline_stim", "name": "Adrenaline Stim", "cd": 14.0, "desc": "+40% Speed & Fire Rate to nearby squad (10s)"},
		],
		"summary": "Exo-armored field medic flanked by hovering Orb Drones. Keeps exploring squads alive far from base."
	},
	{
		"id": "sharpshooter",
		"name": "Sharpshooter",
		"short_name": "Sharpshooter",
		"role": "Recon Officer & Dual Pistols",
		"model_id": "cmd_sharpshooter",
		"portrait_id": "portrait_cmd_sharpshooter",
		"max_hp": 360,
		"damage": 44,
		"move_speed": 7.5,
		"attack_range": 14.5,
		"attack_cd": 0.8,
		"abilities": ["Piercing Shot", "Signal Flare", "Rapid Volley"],
		"ability_specs": [
			{"id": "piercing_shot", "name": "Piercing Shot", "cd": 8.0, "desc": "150 high-impact damage shot at long range"},
			{"id": "signal_flare", "name": "Signal Flare", "cd": 14.0, "desc": "Launch bright aerial flare lighting dark nights (25s)"},
			{"id": "rapid_volley", "name": "Rapid Volley", "cd": 11.0, "desc": "Fire 5 rapid dual-pistol shots at nearby zombies"},
		],
		"summary": "High-mobility dual-pistol recon officer. Illuminates dark night zones with flares and snipes dangerous elites."
	},
	{
		"id": "forger",
		"name": "Forger",
		"short_name": "Forger",
		"role": "Master Blacksmith & Bruiser",
		"model_id": "cmd_forger",
		"portrait_id": "portrait_cmd_forger",
		"max_hp": 520,
		"damage": 48,
		"move_speed": 6.2,
		"attack_range": 2.9,
		"attack_cd": 0.9,
		"abilities": ["Forge Hammer Slam", "Masterwork Temper", "Deploy Molten Anvil"],
		"ability_specs": [
			{"id": "hammer_slam", "name": "Hammer Slam", "cd": 10.0, "desc": "100 molten AoE slam crushing zombies in 6.2m"},
			{"id": "masterwork_temper", "name": "Temper Buff", "cd": 15.0, "desc": "+45% Damage & +80 HP temper to nearby allies (12s)"},
			{"id": "deploy_anvil", "name": "Molten Anvil", "cd": 20.0, "desc": "Drop blazing Anvil lighting night & scorching zombies (45s)"},
		],
		"summary": "Tall horned-helm scrap-smith wielding a molten Forge-Hammer. Drops a blazing Anvil that lights the night and buffs troops."
	},
]


func get_commander_def(commander_id: String) -> Dictionary:
	for def in COMMANDER_DEFS:
		if def["id"] == commander_id:
			return def
	return COMMANDER_DEFS[0]


func get_troop_def(troop_id: String) -> Dictionary:
	for def in TROOP_DEFS:
		if def["id"] == troop_id:
			return def
	return TROOP_DEFS[0]


func get_build_def(build_id: String) -> Dictionary:
	for def in BUILD_DEFS:
		if def["id"] == build_id:
			return def
	return BUILD_DEFS[0]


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


func can_afford(cost: Dictionary) -> bool:
	var req_wood: int = cost.get("wood", 0)
	var req_scrap: int = cost.get("scrap", 0)
	var req_food: int = cost.get("food", 0)
	var req_sup: int = cost.get("supply", 0)
	if wood < req_wood or scrap < req_scrap or food < req_food:
		return false
	if req_sup > 0 and supply_used + req_sup > supply_max:
		return false
	return true


func try_spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	wood -= cost.get("wood", 0)
	scrap -= cost.get("scrap", 0)
	food -= cost.get("food", 0)
	supply_used += cost.get("supply", 0)
	resources_changed.emit()
	return true


func try_upgrade_hq() -> bool:
	var next_tier := hq_tier + 1
	if not HQ_UPGRADE_COSTS.has(next_tier):
		notify("Command HQ is already at maximum Tier 3!", Color(1.0, 0.85, 0.4))
		return false
	var cost: Dictionary = HQ_UPGRADE_COSTS[next_tier]
	if not try_spend(cost):
		notify("Need %d Wood, %d Scrap, %d Food for HQ Tier %d!" % [cost["wood"], cost["scrap"], cost["food"], next_tier], Color(1.0, 0.45, 0.4))
		return false
	hq_tier = next_tier
	supply_max += cost.get("supply_bonus", 12)
	hq_tier_changed.emit(hq_tier)
	resources_changed.emit()
	if hq_tier == 2:
		notify("HQ Upgraded to Tier 2! 2nd Commander Slot & Heavy Troops Unlocked!", Color(0.45, 0.92, 1.0))
	elif hq_tier >= 3:
		notify("HQ Upgraded to Tier 3! UNLIMITED Commanders Unlocked!", Color(1.0, 0.88, 0.35))
	return true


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


func notify(text: String, color: Color = Color(0.92, 0.96, 1.0)) -> void:
	status_message.emit(text, color)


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
