extends Node
## Central read-only loader for all registered 3D .glb models and 2D UI assets
## listed in ASSET_SYNC.md Section 3.

const MODELS: Dictionary = {
	# Buildings (8 — 5 approved urban + 3 micro-voxel livestock farms)
	"hq_fire_station": "res://assets/models_3d/models/buildings/hq_fire_station.glb",
	"med_clinic_tent": "res://assets/models_3d/models/buildings/med_clinic_tent.glb",
	"rooftop_greenhouse": "res://assets/models_3d/models/buildings/rooftop_greenhouse.glb",
	"scrap_foundry": "res://assets/models_3d/models/buildings/scrap_foundry.glb",
	"shelter_apartment": "res://assets/models_3d/models/buildings/shelter_apartment.glb",
	"farm_cattle_ranch": "res://assets/models_3d/models/buildings/farm_cattle_ranch.glb",
	"farm_chicken_coop": "res://assets/models_3d/models/buildings/farm_chicken_coop.glb",
	"farm_pig_pen": "res://assets/models_3d/models/buildings/farm_pig_pen.glb",

	# Tier 1 Wooden Palisade Fortifications (10 — low-poly, 4.0m / 8.0m snap grid)
	"wall_wood_straight": "res://assets/models_3d/models/fortifications/wall_wood_straight.glb",
	"wall_wood_corner": "res://assets/models_3d/models/fortifications/wall_wood_corner.glb",
	"wall_wood_t_junction": "res://assets/models_3d/models/fortifications/wall_wood_t_junction.glb",
	"wall_wood_cross": "res://assets/models_3d/models/fortifications/wall_wood_cross.glb",
	"wall_wood_endcap": "res://assets/models_3d/models/fortifications/wall_wood_endcap.glb",
	"wall_wood_gate_frame": "res://assets/models_3d/models/fortifications/wall_wood_gate_frame.glb",
	"wall_wood_gate_door_left": "res://assets/models_3d/models/fortifications/wall_wood_gate_door_left.glb",
	"wall_wood_gate_door_right": "res://assets/models_3d/models/fortifications/wall_wood_gate_door_right.glb",
	"wall_wood_damaged": "res://assets/models_3d/models/fortifications/wall_wood_damaged.glb",
	"tower_wood_watchtower": "res://assets/models_3d/models/fortifications/tower_wood_watchtower.glb",

	# Tier 2 Concrete & Steel Fortifications (10 — low-poly, 4.0m / 8.0m snap grid)
	"barricade_wall_straight": "res://assets/models_3d/models/fortifications/barricade_wall_straight.glb",
	"barricade_wall_corner": "res://assets/models_3d/models/fortifications/barricade_wall_corner.glb",
	"barricade_wall_corner_snap": "res://assets/models_3d/models/fortifications/barricade_wall_corner_snap.glb",
	"barricade_wall_t_junction": "res://assets/models_3d/models/fortifications/barricade_wall_t_junction.glb",
	"barricade_wall_cross": "res://assets/models_3d/models/fortifications/barricade_wall_cross.glb",
	"barricade_wall_endcap": "res://assets/models_3d/models/fortifications/barricade_wall_endcap.glb",
	"barricade_wall_rampart": "res://assets/models_3d/models/fortifications/barricade_wall_rampart.glb",
	"barricade_wall_damaged": "res://assets/models_3d/models/fortifications/barricade_wall_damaged.glb",
	"barricade_gate_closed": "res://assets/models_3d/models/fortifications/barricade_gate_closed.glb",
	"barricade_gate_open": "res://assets/models_3d/models/fortifications/barricade_gate_open.glb",
	"checkpoint_gatehouse": "res://assets/models_3d/models/fortifications/checkpoint_gatehouse.glb",
	"watchtower_spotlight": "res://assets/models_3d/models/fortifications/watchtower_spotlight.glb",

	# Outer Traps & Commander Deployables (5)
	"fort_wood_spikes": "res://assets/models_3d/models/fortifications/fort_wood_spikes.glb",
	"fort_barbed_wire": "res://assets/models_3d/models/fortifications/fort_barbed_wire.glb",
	"deploy_auto_turret": "res://assets/models_3d/models/fortifications/deploy_auto_turret.glb",
	"deploy_molten_anvil": "res://assets/models_3d/models/fortifications/deploy_molten_anvil.glb",
	"deploy_medic_drone": "res://assets/models_3d/models/fortifications/deploy_medic_drone.glb",

	# Human Troops (8 — 7-node articulated low-poly)
	"char_scavenger_worker": "res://assets/models_3d/models/characters/char_scavenger_worker.glb",
	"char_survivor_scout": "res://assets/models_3d/models/characters/char_survivor_scout.glb",
	"char_wall_guard": "res://assets/models_3d/models/characters/char_wall_guard.glb",
	"char_melee_machete": "res://assets/models_3d/models/characters/char_melee_machete.glb",
	"char_field_medic": "res://assets/models_3d/models/characters/char_field_medic.glb",
	"char_grenadier": "res://assets/models_3d/models/characters/char_grenadier.glb",
	"char_sniper": "res://assets/models_3d/models/characters/char_sniper.glb",
	"char_flamethrower": "res://assets/models_3d/models/characters/char_flamethrower.glb",

	# Commander Heroes (6 variants — 7-node articulated low-poly)
	"cmd_vanguard": "res://assets/models_3d/models/characters/cmd_vanguard.glb",
	"cmd_vanguard_chainsword": "res://assets/models_3d/models/characters/cmd_vanguard_chainsword.glb",
	"cmd_engineer": "res://assets/models_3d/models/characters/cmd_engineer.glb",
	"cmd_medic": "res://assets/models_3d/models/characters/cmd_medic.glb",
	"cmd_sharpshooter": "res://assets/models_3d/models/characters/cmd_sharpshooter.glb",
	"cmd_forger": "res://assets/models_3d/models/characters/cmd_forger.glb",

	# Zombies & Overlord Boss (8 — 7-node articulated low-poly)
	"zombie_shambler": "res://assets/models_3d/models/characters/zombie_shambler.glb",
	"zombie_runner": "res://assets/models_3d/models/characters/zombie_runner.glb",
	"zombie_riot_brute": "res://assets/models_3d/models/characters/zombie_riot_brute.glb",
	"zombie_spitter": "res://assets/models_3d/models/characters/zombie_spitter.glb",
	"zombie_stitched_hulk": "res://assets/models_3d/models/characters/zombie_stitched_hulk.glb",
	"zombie_bone_brute": "res://assets/models_3d/models/characters/zombie_bone_brute.glb",
	"zombie_claw_mutant": "res://assets/models_3d/models/characters/zombie_claw_mutant.glb",
	"cmd_zombie_overlord": "res://assets/models_3d/models/characters/cmd_zombie_overlord.glb",

	# Vehicles (4 — incl. 5-seat Army Jeep with Seat_0..Seat_4)
	"vehicle_army_jeep": "res://assets/models_3d/models/vehicles/vehicle_army_jeep.glb",
	"vehicle_armored_pickup": "res://assets/models_3d/models/vehicles/vehicle_armored_pickup.glb",
	"vehicle_police_cruiser": "res://assets/models_3d/models/vehicles/vehicle_police_cruiser.glb",
	"vehicle_wrecked_sedan": "res://assets/models_3d/models/vehicles/vehicle_wrecked_sedan.glb",

	# Urban & Wilderness Props (8)
	"prop_burn_barrel": "res://assets/models_3d/models/props/prop_burn_barrel.glb",
	"prop_concrete_roadblock": "res://assets/models_3d/models/props/prop_concrete_roadblock.glb",
	"prop_dead_tree": "res://assets/models_3d/models/props/prop_dead_tree.glb",
	"prop_dumpster": "res://assets/models_3d/models/props/prop_dumpster.glb",
	"prop_overgrown_tree": "res://assets/models_3d/models/props/prop_overgrown_tree.glb",
	"prop_rubble_pile": "res://assets/models_3d/models/props/prop_rubble_pile.glb",
	"prop_streetlamp": "res://assets/models_3d/models/props/prop_streetlamp.glb",
	"prop_supply_crates": "res://assets/models_3d/models/props/prop_supply_crates.glb",

	# GridMap Urban Tiles (3 — 4.0m × 4.0m)
	"tile_asphalt_road": "res://assets/models_3d/models/tiles/tile_asphalt_road.glb",
	"tile_sidewalk_curb": "res://assets/models_3d/models/tiles/tile_sidewalk_curb.glb",
	"tile_overgrown_lot": "res://assets/models_3d/models/tiles/tile_overgrown_lot.glb",
}

const UI_TEXTURES: Dictionary = {
	# Status & Command Icons (64×64)
	"icon_wood": "res://assets/ui/icon_wood.png",
	"icon_scrap": "res://assets/ui/icon_primary.png",
	"icon_food": "res://assets/ui/icon_food.png",
	"icon_supply": "res://assets/ui/icon_supply.png",
	"icon_wave": "res://assets/ui/icon_wave.png",
	"icon_move": "res://assets/ui/icon_move.png",
	"icon_attack": "res://assets/ui/icon_attack.png",
	"icon_stop": "res://assets/ui/icon_stop.png",
	"icon_build": "res://assets/ui/icon_build.png",
	"icon_repair": "res://assets/ui/icon_repair.png",
	"icon_upgrade": "res://assets/ui/icon_upgrade.png",

	# 9-Slice UI Chrome
	"ui_panel_frame": "res://assets/ui/ui_panel_frame.png",
	"ui_button_normal": "res://assets/ui/ui_button_normal.png",
	"ui_button_hover": "res://assets/ui/ui_button_hover.png",

	# Commander Portraits (128×128 gold-rimmed)
	"portrait_cmd_vanguard": "res://assets/ui/portrait_cmd_vanguard.png",
	"portrait_cmd_vanguard_chainsword": "res://assets/ui/portrait_cmd_vanguard_chainsword.png",
	"portrait_cmd_engineer": "res://assets/ui/portrait_cmd_engineer.png",
	"portrait_cmd_medic": "res://assets/ui/portrait_cmd_medic.png",
	"portrait_cmd_sharpshooter": "res://assets/ui/portrait_cmd_sharpshooter.png",
	"portrait_cmd_forger": "res://assets/ui/portrait_cmd_forger.png",

	# Troop & Vehicle Portraits (128×128)
	"portrait_worker": "res://assets/ui/portrait_worker.png",
	"portrait_melee": "res://assets/ui/portrait_melee.png",
	"portrait_ranged": "res://assets/ui/portrait_ranged.png",
	"portrait_specialist": "res://assets/ui/portrait_specialist.png",
	"portrait_char_melee_machete": "res://assets/ui/portrait_char_melee_machete.png",
	"portrait_char_field_medic": "res://assets/ui/portrait_char_field_medic.png",
	"portrait_char_grenadier": "res://assets/ui/portrait_char_grenadier.png",
	"portrait_char_sniper": "res://assets/ui/portrait_char_sniper.png",
	"portrait_char_flamethrower": "res://assets/ui/portrait_char_flamethrower.png",
	"portrait_vehicle_army_jeep": "res://assets/ui/portrait_vehicle_army_jeep.png",

	# Building & Fortification Portraits (128×128)
	"portrait_hq": "res://assets/ui/portrait_hq.png",
	"portrait_shelter": "res://assets/ui/portrait_shelter.png",
	"portrait_barracks": "res://assets/ui/portrait_barracks.png",
	"portrait_armory": "res://assets/ui/portrait_armory.png",
	"portrait_watchtower": "res://assets/ui/portrait_watchtower.png",
	"portrait_wall_wood": "res://assets/ui/portrait_wall_wood.png",
	"portrait_gate_wood": "res://assets/ui/portrait_gate_wood.png",
	"portrait_watchtower_wood": "res://assets/ui/portrait_watchtower_wood.png",
	"portrait_wall_concrete": "res://assets/ui/portrait_wall_concrete.png",
	"portrait_gate": "res://assets/ui/portrait_gate.png",
	"portrait_spikes": "res://assets/ui/portrait_spikes.png",
	"portrait_barbed_wire": "res://assets/ui/portrait_barbed_wire.png",
	"portrait_farm_cattle": "res://assets/ui/portrait_farm_cattle.png",
	"portrait_farm_chicken": "res://assets/ui/portrait_farm_chicken.png",
	"portrait_farm_pig": "res://assets/ui/portrait_farm_pig.png",

	# Zombie & Boss Portraits
	"portrait_zombie_stitched_hulk": "res://assets/ui/portrait_zombie_stitched_hulk.png",
	"portrait_zombie_bone_brute": "res://assets/ui/portrait_zombie_bone_brute.png",
	"portrait_zombie_claw_mutant": "res://assets/ui/portrait_zombie_claw_mutant.png",
	"portrait_cmd_zombie_overlord": "res://assets/ui/portrait_cmd_zombie_overlord.png",
}

const ANIMATOR_SCRIPT_PATH := "res://assets/models_3d/scripts/voxel_unit_animator.gd"

const FLAT_PROP_SHADER_PATH := "res://shaders/flat_shaded_prop.gdshader"
const WIND_TREE_SHADER_PATH := "res://shaders/wind_tree.gdshader"
const TREE_MODEL_IDS: PackedStringArray = ["prop_overgrown_tree", "prop_dead_tree"]

var _scene_cache: Dictionary = {}
var _tex_cache: Dictionary = {}
var _mesh_cache: Dictionary = {}
var _animator_script: Script = null
var _flat_prop_shader: Shader = null
var _wind_tree_shader: Shader = null
var _flat_mat_cache: Dictionary = {}
var _wind_tree_mat: ShaderMaterial = null


func get_model_scene(id: String) -> PackedScene:
	if _scene_cache.has(id):
		return _scene_cache[id]
	if not MODELS.has(id):
		push_error("AssetCatalog: unknown 3D model id '%s'" % id)
		return null
	var path: String = MODELS[id]
	var res := load(path)
	if res is PackedScene:
		_scene_cache[id] = res
		return res
	push_error("AssetCatalog: failed to load PackedScene at '%s'" % path)
	return null


func instantiate_model(id: String, max_view_distance: float = 150.0, cast_shadows: bool = true) -> Node3D:
	var scene := get_model_scene(id)
	if scene == null:
		return null
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return null
	var is_tree := TREE_MODEL_IDS.has(id)
	_configure_meshes_recursive(inst, max_view_distance, cast_shadows, is_tree)
	return inst


func update_cloud_shadow_strength(strength: float) -> void:
	if _wind_tree_mat != null:
		_wind_tree_mat.set_shader_parameter("cloud_shadow_strength", strength * 0.88)
	for mat in _flat_mat_cache.values():
		if mat is ShaderMaterial:
			(mat as ShaderMaterial).set_shader_parameter("cloud_shadow_strength", strength * 0.72)


func clear_runtime_shaders() -> void:
	_flat_mat_cache.clear()
	_wind_tree_mat = null
	_flat_prop_shader = null
	_wind_tree_shader = null


func get_first_mesh(id: String) -> Mesh:
	if _mesh_cache.has(id):
		return _mesh_cache[id]
	var scene := get_model_scene(id)
	if scene == null:
		return null
	var temp := scene.instantiate()
	var found := _find_first_mesh_recursive(temp)
	temp.free()
	if found != null:
		_mesh_cache[id] = found
	return found


func get_ui_texture(id: String) -> Texture2D:
	if _tex_cache.has(id):
		return _tex_cache[id]
	if not UI_TEXTURES.has(id):
		push_error("AssetCatalog: unknown UI texture id '%s'" % id)
		return null
	var tex := load(UI_TEXTURES[id]) as Texture2D
	if tex != null:
		_tex_cache[id] = tex
	return tex


func attach_unit_animator(model_root: Node3D, is_zombie: bool = false, walk_speed: float = 8.0) -> Node:
	if _animator_script == null:
		_animator_script = load(ANIMATOR_SCRIPT_PATH) as Script
	if _animator_script == null or model_root == null:
		return null
	model_root.set_script(_animator_script)
	model_root.set("is_zombie", is_zombie)
	model_root.set("walk_speed", walk_speed)
	return model_root


func verify_all_registered_assets() -> Dictionary:
	var missing_models: Array[String] = []
	for id in MODELS.keys():
		if not ResourceLoader.exists(MODELS[id]):
			missing_models.append(id)
	var missing_textures: Array[String] = []
	for id in UI_TEXTURES.keys():
		if not ResourceLoader.exists(UI_TEXTURES[id]):
			missing_textures.append(id)
	return {
		"model_count": MODELS.size(),
		"texture_count": UI_TEXTURES.size(),
		"missing_models": missing_models,
		"missing_textures": missing_textures,
	}


func _get_wind_tree_material() -> ShaderMaterial:
	if _wind_tree_mat != null:
		return _wind_tree_mat
	if _wind_tree_shader == null:
		_wind_tree_shader = load(WIND_TREE_SHADER_PATH) as Shader
	if _wind_tree_shader == null:
		return null
	_wind_tree_mat = ShaderMaterial.new()
	_wind_tree_mat.shader = _wind_tree_shader
	return _wind_tree_mat


func _get_flat_prop_material(src: StandardMaterial3D) -> ShaderMaterial:
	if _flat_prop_shader == null:
		_flat_prop_shader = load(FLAT_PROP_SHADER_PATH) as Shader
	if _flat_prop_shader == null:
		return null
	var r_key := int(round(src.roughness * 20.0))
	var m_key := int(round(src.metallic * 20.0))
	var c_key := src.albedo_color.to_html(false)
	var v_key := 1 if src.vertex_color_use_as_albedo else 0
	var key := "%d_%d_%s_%d" % [r_key, m_key, c_key, v_key]
	if _flat_mat_cache.has(key):
		return _flat_mat_cache[key] as ShaderMaterial
	var smat := ShaderMaterial.new()
	smat.shader = _flat_prop_shader
	smat.set_shader_parameter("albedo_tint", src.albedo_color)
	smat.set_shader_parameter("roughness_val", clampf(src.roughness, 0.25, 0.96))
	smat.set_shader_parameter("metallic_val", src.metallic)
	smat.set_shader_parameter("specular_val", 0.22 if src.metallic > 0.2 else 0.14)
	smat.set_shader_parameter("use_vertex_color", src.vertex_color_use_as_albedo)
	_flat_mat_cache[key] = smat
	return smat


func _configure_meshes_recursive(node: Node, max_dist: float, cast_shadows: bool, is_tree: bool = false) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if max_dist > 0.0:
			mi.visibility_range_end = max_dist
			mi.visibility_range_end_margin = 10.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null:
			if is_tree:
				var wmat := _get_wind_tree_material()
				if wmat != null:
					mi.material_override = wmat
			else:
				for s in range(mi.mesh.get_surface_count()):
					var mat := mi.get_active_material(s)
					if mat is StandardMaterial3D:
						var sm := mat as StandardMaterial3D
						# Preserve emissive glows (torches, eyes, fire station windows) & textured/transparent glass untouched
						if not sm.emission_enabled and sm.albedo_texture == null and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
							var fmat := _get_flat_prop_material(sm)
							if fmat != null:
								mi.set_surface_override_material(s, fmat)
	for child in node.get_children():
		_configure_meshes_recursive(child, max_dist, cast_shadows, is_tree)


func _find_first_mesh_recursive(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return (node as MeshInstance3D).mesh
	for child in node.get_children():
		var m := _find_first_mesh_recursive(child)
		if m != null:
			return m
	return null
