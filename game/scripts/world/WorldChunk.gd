extends Node3D
class_name WorldChunk
## A single 16×16-tile (64m × 64m) deterministic procedural open-world chunk.
## Uses MultiMeshInstance3D batching for terrain tiles & decorative props,
## plus visibility ranges and frustum culling controlled by InfiniteWorldManager.

const TILE_SIZE: float = 4.0
const TILES_PER_SIDE: int = 16
const CHUNK_WORLD_SIZE: float = TILE_SIZE * float(TILES_PER_SIDE) # 64.0m

var chunk_coord: Vector2i = Vector2i.ZERO
var world_aabb: AABB = AABB()
var prop_count: int = 0
var night_lights: Array[OmniLight3D] = []
var resource_nodes: Array[ResourceNode] = []
var on_resource_depleted: Callable

static var _tile_box_mesh: BoxMesh = null
static var _tile_material: StandardMaterial3D = null
static var _tuft_mesh: PrismMesh = null
static var _tuft_material: StandardMaterial3D = null


static func _ensure_shared_meshes() -> void:
	if _tile_box_mesh == null:
		_tile_box_mesh = BoxMesh.new()
		_tile_box_mesh.size = Vector3(TILE_SIZE, 0.4, TILE_SIZE)
	if _tile_material == null:
		_tile_material = StandardMaterial3D.new()
		_tile_material.vertex_color_use_as_albedo = true
		_tile_material.roughness = 0.92
		_tile_material.metallic = 0.0
	if _tuft_mesh == null:
		_tuft_mesh = PrismMesh.new()
		_tuft_mesh.size = Vector3(0.45, 0.36, 0.45)
	if _tuft_material == null:
		_tuft_material = StandardMaterial3D.new()
		_tuft_material.vertex_color_use_as_albedo = true
		_tuft_material.roughness = 0.9
		_tuft_material.metallic = 0.0


static func clear_static_caches() -> void:
	_tile_box_mesh = null
	_tile_material = null
	_tuft_mesh = null
	_tuft_material = null


func build_chunk(coord: Vector2i, seed_val: int, noise: FastNoiseLite, delta_data: Dictionary = {}) -> void:
	_ensure_shared_meshes()
	chunk_coord = coord
	name = "Chunk_%d_%d" % [coord.x, coord.y]

	var origin_x := float(coord.x) * CHUNK_WORLD_SIZE
	var origin_z := float(coord.y) * CHUNK_WORLD_SIZE
	position = Vector3(origin_x, 0.0, origin_z)

	# Generous vertical + horizontal margin so tall trees/buildings never pop at screen edges
	world_aabb = AABB(
		Vector3(origin_x - 6.0, -2.0, origin_z - 6.0),
		Vector3(CHUNK_WORLD_SIZE + 12.0, 24.0, CHUNK_WORLD_SIZE + 12.0)
	)

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(coord.x, coord.y, seed_val))

	# 1. Batched Ground MultiMesh (256 tiles -> 1 draw call!)
	var ground_mm := MultiMesh.new()
	ground_mm.transform_format = MultiMesh.TRANSFORM_3D
	ground_mm.use_colors = true
	ground_mm.mesh = _tile_box_mesh
	ground_mm.instance_count = TILES_PER_SIDE * TILES_PER_SIDE

	var ground_node := MultiMeshInstance3D.new()
	ground_node.name = "GroundBatch"
	ground_node.multimesh = ground_mm
	ground_node.material_override = _tile_material
	ground_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground_node)

	# 2. Batched Low-Poly Grass Tufts (hundreds of blades -> 1 draw call!)
	var tuft_transforms: Array[Transform3D] = []
	var tuft_colors: Array[Color] = []

	# 3. Road & Prop Containers
	var props_root := Node3D.new()
	props_root.name = "Props"
	add_child(props_root)

	var idx := 0
	for tz in range(TILES_PER_SIDE):
		for tx in range(TILES_PER_SIDE):
			var local_x := (float(tx) + 0.5) * TILE_SIZE
			var local_z := (float(tz) + 0.5) * TILE_SIZE
			var wx := origin_x + local_x
			var wz := origin_z + local_z
			var dist_from_origin := Vector2(wx, wz).length()

			# Determine tile type: ruined city road corridors every 2 chunks, starting settlement pad, or wilderness/blight
			var gx := coord.x * TILES_PER_SIDE + tx
			var gz := coord.y * TILES_PER_SIDE + tz
			var is_road_x := (posmod(gx, 32) == 14 or posmod(gx, 32) == 15) and dist_from_origin > 28.0
			var is_road_z := (posmod(gz, 32) == 14 or posmod(gz, 32) == 15) and dist_from_origin > 28.0
			var is_road := is_road_x or is_road_z
			var is_sidewalk := (not is_road) and (
				(posmod(gx, 32) == 13 or posmod(gx, 32) == 16 or posmod(gz, 32) == 13 or posmod(gz, 32) == 16)
				and dist_from_origin > 28.0
			)
			var is_base_clearing := dist_from_origin < 27.0
			var n := noise.get_noise_2d(wx * 0.018, wz * 0.018)
			var is_blight := (not is_base_clearing) and (not is_road) and dist_from_origin > 75.0 and n < -0.24

			var col: Color
			var y_offset: float = -0.2
			if is_road:
				col = Color(0.22, 0.23, 0.26)
				y_offset = -0.22
			elif is_sidewalk:
				col = Color(0.46, 0.48, 0.46)
				y_offset = -0.18
			elif is_base_clearing:
				# Packed earth courtyard inside 8x8 fort (±14m), rich meadow grass outside
				if absf(wx) <= 14.5 and absf(wz) <= 14.5:
					var shade := rng.randf_range(-0.025, 0.025)
					col = Color(0.46 + shade, 0.38 + shade, 0.27 + shade)
				else:
					var gshade := rng.randf_range(-0.025, 0.025)
					col = Color(0.32 + gshade, 0.43 + gshade, 0.20 + gshade)
			elif is_blight:
				var bshade := rng.randf_range(-0.025, 0.025)
				col = Color(0.20 + bshade, 0.26 + bshade, 0.19 + bshade)
			else:
				# Rich warm stylized low-poly green palette matching BrainchildPL reference
				var tone := clampf((n + 1.0) * 0.5, 0.0, 1.0)
				var jitter := rng.randf_range(-0.02, 0.02)
				col = Color(
					lerpf(0.28, 0.37, tone) + jitter,
					lerpf(0.38, 0.48, tone) + jitter,
					lerpf(0.17, 0.22, tone) + jitter
				)
				y_offset = -0.20 + rng.randf_range(-0.02, 0.02)

			var xf := Transform3D(Basis.IDENTITY, Vector3(local_x, y_offset, local_z))
			ground_mm.set_instance_transform(idx, xf)
			ground_mm.set_instance_color(idx, col)
			idx += 1

			# Skip prop placement inside the starting settlement pad or cleared delta tiles
			if dist_from_origin < 27.5:
				continue
			var tile_key := "%d,%d" % [tx, tz]
			if delta_data.has(tile_key):
				continue

			# Spawn sparse tufts on natural grass
			if (not is_road) and (not is_sidewalk) and (not is_blight) and rng.randf() < 0.28:
				var tpos := Vector3(local_x + rng.randf_range(-1.4, 1.4), 0.14, local_z + rng.randf_range(-1.4, 1.4))
				var rot := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
				var sc := Vector3.ONE * rng.randf_range(0.75, 1.35)
				tuft_transforms.append(Transform3D(rot.scaled(sc), tpos))
				tuft_colors.append(Color(0.38, 0.56, 0.22))

			# Spawn streetlamps & wrecked cars along ruined roads (Scrap resource nodes!)
			if is_sidewalk and (posmod(gx, 6) == 0 or posmod(gz, 6) == 0) and rng.randf() < 0.30:
				_spawn_prop(props_root, "prop_streetlamp", Vector3(local_x, 0.0, local_z), rng.randi() % 4, true)
			elif is_road and rng.randf() < 0.032:
				var veh := "vehicle_wrecked_sedan" if rng.randf() < 0.72 else "vehicle_police_cruiser"
				var yaw_idx := 0 if is_road_x else 1
				_spawn_resource_node(props_root, ResourceNode.Kind.SCRAP, veh, 140, Vector3(local_x, 0.0, local_z), tile_key, yaw_idx)
			elif is_road and rng.randf() < 0.02:
				_spawn_prop(props_root, "prop_concrete_roadblock", Vector3(local_x, 0.0, local_z), rng.randi() % 4, false, 110.0)
			elif (not is_road) and (not is_sidewalk):
				var roll := rng.randf()
				if is_blight:
					if roll < 0.055:
						_spawn_prop(props_root, "prop_dead_tree", Vector3(local_x, 0.0, local_z), rng.randi() % 4, false, 130.0)
					elif roll < 0.08:
						_spawn_prop(props_root, "prop_rubble_pile", Vector3(local_x, 0.0, local_z), rng.randi() % 4, false, 115.0)
				else:
					# Forest pockets (Wood resource nodes!) & urban salvage props
					var forest_chance := 0.14 if n > 0.12 else 0.045
					if roll < forest_chance:
						var tree_id := "prop_overgrown_tree" if rng.randf() < 0.84 else "prop_dead_tree"
						_spawn_resource_node(props_root, ResourceNode.Kind.WOOD, tree_id, 120, Vector3(local_x + rng.randf_range(-0.6, 0.6), 0.0, local_z + rng.randf_range(-0.6, 0.6)), tile_key, rng.randi() % 4)
					elif roll < forest_chance + 0.012:
						_spawn_prop(props_root, "prop_rubble_pile", Vector3(local_x, 0.0, local_z), rng.randi() % 4, false, 115.0)
					elif roll < forest_chance + 0.018:
						_spawn_resource_node(props_root, ResourceNode.Kind.SCRAP, "prop_supply_crates", 100, Vector3(local_x, 0.0, local_z), tile_key, rng.randi() % 4)
					elif roll < forest_chance + 0.022:
						_spawn_prop(props_root, "prop_dumpster", Vector3(local_x, 0.0, local_z), rng.randi() % 4, false, 110.0)

	if tuft_transforms.size() > 0:
		var tuft_mm := MultiMesh.new()
		tuft_mm.transform_format = MultiMesh.TRANSFORM_3D
		tuft_mm.use_colors = true
		tuft_mm.mesh = _tuft_mesh
		tuft_mm.instance_count = tuft_transforms.size()
		for i in range(tuft_transforms.size()):
			tuft_mm.set_instance_transform(i, tuft_transforms[i])
			tuft_mm.set_instance_color(i, tuft_colors[i])
		var tuft_node := MultiMeshInstance3D.new()
		tuft_node.name = "GrassTuftBatch"
		tuft_node.multimesh = tuft_mm
		tuft_node.material_override = _tuft_material
		tuft_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tuft_node.visibility_range_end = 90.0
		add_child(tuft_node)


func _spawn_resource_node(parent: Node3D, rkind: ResourceNode.Kind, model_id: String, amount: int, local_pos: Vector3, tile_key: String, rot_steps: int) -> void:
	var rn := ResourceNode.new()
	rn.position = local_pos
	parent.add_child(rn)
	rn.setup(rkind, model_id, amount, chunk_coord, tile_key, rot_steps)
	rn.depleted.connect(func(n: ResourceNode):
		resource_nodes.erase(n)
		if on_resource_depleted.is_valid():
			on_resource_depleted.call(chunk_coord, tile_key)
	)
	resource_nodes.append(rn)
	prop_count += 1


func _spawn_prop(parent: Node3D, model_id: String, local_pos: Vector3, rot_steps: int, add_lamp_light: bool = false, view_dist: float = 125.0) -> void:
	var inst := AssetCatalog.instantiate_model(model_id, view_dist, true)
	if inst == null:
		return
	inst.position = local_pos
	inst.rotation.y = float(rot_steps) * (PI * 0.5)
	parent.add_child(inst)
	prop_count += 1

	if add_lamp_light:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0.0, 4.1, 0.0)
		lamp.light_color = Color(1.0, 0.78, 0.48)
		lamp.light_energy = 0.0
		lamp.omni_range = 13.0
		lamp.omni_attenuation = 1.6
		lamp.shadow_enabled = false
		inst.add_child(lamp)
		night_lights.append(lamp)


func set_night_light_factor(factor: float) -> void:
	var energy := factor * 2.2
	for l in night_lights:
		if is_instance_valid(l):
			l.light_energy = energy
			l.visible = factor > 0.05
