extends Node3D
class_name WorldChunk
## A single 16×16-tile (64m × 64m) deterministic procedural open-world chunk.
## Uses a true faceted low-poly triangulated terrain ArrayMesh (1 draw call) with crisp flat shading
## & animated moving cloud shadows, plus GPU-instanced swaying 3-blade grass tufts & wildflowers.

const TILE_SIZE: float = 4.0
const TILES_PER_SIDE: int = 16
const CHUNK_WORLD_SIZE: float = TILE_SIZE * float(TILES_PER_SIDE) # 64.0m

const TERRAIN_SHADER_PATH := "res://shaders/flat_terrain.gdshader"
const GRASS_SHADER_PATH := "res://shaders/wind_grass.gdshader"

var chunk_coord: Vector2i = Vector2i.ZERO
var world_aabb: AABB = AABB()
var prop_count: int = 0
var night_lights: Array[OmniLight3D] = []
var resource_nodes: Array[ResourceNode] = []
var on_resource_depleted: Callable

static var _terrain_material: ShaderMaterial = null
static var _tuft_mesh: ArrayMesh = null
static var _tuft_material: ShaderMaterial = null
static var _pebble_mesh: ArrayMesh = null


static func _ensure_shared_meshes() -> void:
	if _terrain_material == null:
		var tshader := load(TERRAIN_SHADER_PATH) as Shader
		if tshader != null:
			_terrain_material = ShaderMaterial.new()
			_terrain_material.shader = tshader
	if _tuft_mesh == null:
		_tuft_mesh = _make_lush_grass_cluster_mesh()
	if _tuft_material == null:
		var gshader := load(GRASS_SHADER_PATH) as Shader
		if gshader != null:
			_tuft_material = ShaderMaterial.new()
			_tuft_material.shader = gshader
	if _pebble_mesh == null:
		_pebble_mesh = _make_faceted_pebble_mesh()


static func set_cloud_shadow_strength(strength: float) -> void:
	if _terrain_material != null:
		_terrain_material.set_shader_parameter("cloud_shadow_strength", strength)
	if _tuft_material != null:
		_tuft_material.set_shader_parameter("cloud_shadow_strength", strength)


static func clear_static_caches() -> void:
	_terrain_material = null
	_tuft_mesh = null
	_tuft_material = null
	_pebble_mesh = null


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
		Vector3(CHUNK_WORLD_SIZE + 12.0, 26.0, CHUNK_WORLD_SIZE + 12.0)
	)

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(coord.x, coord.y, seed_val))

	# 1. True Faceted Low-Poly Terrain Surface Mesh (1 draw call, seamless across chunk borders!)
	var ground_mesh := _build_faceted_terrain_mesh(coord, origin_x, origin_z, noise)
	var ground_node := MeshInstance3D.new()
	ground_node.name = "GroundFacetedMesh"
	ground_node.mesh = ground_mesh
	ground_node.material_override = _terrain_material
	ground_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground_node)

	# 2. Batched Swaying Low-Poly Grass Tufts & Wildflowers + Faceted Pebbles
	var tuft_transforms: Array[Transform3D] = []
	var tuft_colors: Array[Color] = []
	var pebble_transforms: Array[Transform3D] = []
	var pebble_colors: Array[Color] = []

	# 3. Road & Prop Containers
	var props_root := Node3D.new()
	props_root.name = "Props"
	add_child(props_root)

	for tz in range(TILES_PER_SIDE):
		for tx in range(TILES_PER_SIDE):
			var local_x := (float(tx) + 0.5) * TILE_SIZE
			var local_z := (float(tz) + 0.5) * TILE_SIZE
			var wx := origin_x + local_x
			var wz := origin_z + local_z
			var dist_from_origin := Vector2(wx, wz).length()

			var gx := coord.x * TILES_PER_SIDE + tx
			var gz := coord.y * TILES_PER_SIDE + tz
			var is_road_x := (posmod(gx, 32) == 14 or posmod(gx, 32) == 15) and dist_from_origin > 28.0
			var is_road_z := (posmod(gz, 32) == 14 or posmod(gz, 32) == 15) and dist_from_origin > 28.0
			var is_road := is_road_x or is_road_z
			var is_sidewalk := (not is_road) and (
				(posmod(gx, 32) == 13 or posmod(gx, 32) == 16 or posmod(gz, 32) == 13 or posmod(gz, 32) == 16)
				and dist_from_origin > 28.0
			)
			var is_courtyard := absf(wx) <= 14.5 and absf(wz) <= 14.5
			var n := noise.get_noise_2d(wx * 0.018, wz * 0.018)
			var is_blight := (dist_from_origin >= 27.0) and (not is_road) and dist_from_origin > 75.0 and n < -0.24

			# Spawn lush swaying grass clusters on ALL grassy tiles (including meadow outside starter walls!)
			if (not is_road) and (not is_sidewalk) and (not is_courtyard) and (not is_blight):
				var tuft_count := 3 if dist_from_origin >= 27.0 else 2
				for _ti in range(tuft_count):
					if rng.randf() < 0.78:
						var ox := rng.randf_range(-1.75, 1.75)
						var oz := rng.randf_range(-1.75, 1.75)
						var twx := wx + ox
						var twz := wz + oz
						# Keep grass off the fort walls & immediately inside courtyard
						if absf(twx) <= 16.2 and absf(twz) <= 16.2:
							continue
						var gy := _sample_terrain_height(twx, twz, noise)
						var tpos := Vector3(local_x + ox, gy - 0.02, local_z + oz)
						var rot := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
						var sc_xz := rng.randf_range(0.75, 1.38)
						var sc_y := rng.randf_range(0.72, 1.42)
						tuft_transforms.append(Transform3D(rot.scaled(Vector3(sc_xz, sc_y, sc_xz)), tpos))
						var tint := rng.randf()
						if tint < 0.08:
							# Warm golden meadow wildflower tuft
							tuft_colors.append(Color(0.84, 0.76, 0.24))
						elif tint < 0.13:
							# Soft sky-cream wildflower accent
							tuft_colors.append(Color(0.82, 0.86, 0.74))
						else:
							var gs := rng.randf_range(-0.04, 0.05)
							tuft_colors.append(Color(0.32 + gs, 0.56 + gs, 0.19 + gs * 0.5))

				# Occasional faceted low-poly meadow pebbles/stones
				if rng.randf() < 0.22:
					var px := rng.randf_range(-1.6, 1.6)
					var pz := rng.randf_range(-1.6, 1.6)
					if absf(wx + px) > 16.5 or absf(wz + pz) > 16.5:
						var py := _sample_terrain_height(wx + px, wz + pz, noise)
						var prot := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
						var psc := Vector3(rng.randf_range(0.5, 1.25), rng.randf_range(0.35, 0.75), rng.randf_range(0.5, 1.15))
						pebble_transforms.append(Transform3D(prot.scaled(psc), Vector3(local_x + px, py, local_z + pz)))
						var ps := rng.randf_range(0.42, 0.56)
						pebble_colors.append(Color(ps, ps * 0.98, ps * 0.92))

			# Skip prop placement inside the starting settlement pad or cleared delta tiles
			if dist_from_origin < 27.5:
				continue
			var tile_key := "%d,%d" % [tx, tz]
			if delta_data.has(tile_key):
				continue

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
				var py := _sample_terrain_height(wx, wz, noise)
				if is_blight:
					if roll < 0.055:
						_spawn_prop(props_root, "prop_dead_tree", Vector3(local_x, py, local_z), rng.randi() % 4, false, 130.0)
					elif roll < 0.08:
						_spawn_prop(props_root, "prop_rubble_pile", Vector3(local_x, py, local_z), rng.randi() % 4, false, 115.0)
				else:
					# Richer forest pockets (Wood resource nodes — all wind-animated!) & urban salvage props
					var forest_chance := 0.165 if n > 0.10 else 0.055
					if roll < forest_chance:
						var tree_id := "prop_overgrown_tree" if rng.randf() < 0.86 else "prop_dead_tree"
						var tx_off := rng.randf_range(-0.6, 0.6)
						var tz_off := rng.randf_range(-0.6, 0.6)
						var tree_y := _sample_terrain_height(wx + tx_off, wz + tz_off, noise)
						_spawn_resource_node(props_root, ResourceNode.Kind.WOOD, tree_id, 120, Vector3(local_x + tx_off, tree_y, local_z + tz_off), tile_key, rng.randi() % 4)
					elif roll < forest_chance + 0.012:
						_spawn_prop(props_root, "prop_rubble_pile", Vector3(local_x, py, local_z), rng.randi() % 4, false, 115.0)
					elif roll < forest_chance + 0.018:
						_spawn_resource_node(props_root, ResourceNode.Kind.SCRAP, "prop_supply_crates", 100, Vector3(local_x, py, local_z), tile_key, rng.randi() % 4)
					elif roll < forest_chance + 0.022:
						_spawn_prop(props_root, "prop_dumpster", Vector3(local_x, py, local_z), rng.randi() % 4, false, 110.0)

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
		tuft_node.visibility_range_end = 105.0
		add_child(tuft_node)

	if pebble_transforms.size() > 0:
		var peb_mm := MultiMesh.new()
		peb_mm.transform_format = MultiMesh.TRANSFORM_3D
		peb_mm.use_colors = true
		peb_mm.mesh = _pebble_mesh
		peb_mm.instance_count = pebble_transforms.size()
		for i in range(pebble_transforms.size()):
			peb_mm.set_instance_transform(i, pebble_transforms[i])
			peb_mm.set_instance_color(i, pebble_colors[i])
		var peb_node := MultiMeshInstance3D.new()
		peb_node.name = "MeadowPebblesBatch"
		peb_node.multimesh = peb_mm
		peb_node.material_override = _terrain_material
		peb_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		peb_node.visibility_range_end = 88.0
		add_child(peb_node)


func _sample_terrain_height(wx: float, wz: float, noise: FastNoiseLite) -> float:
	# Keep starter base clearing, nearby buildable zone, and roads strictly at Y=0.0 so walls/units sit flush!
	var dist := Vector2(wx, wz).length()
	if dist < 24.0:
		return 0.0
	var gx := int(floor(wx / TILE_SIZE))
	var gz := int(floor(wz / TILE_SIZE))
	var mx := posmod(gx, 32)
	var mz := posmod(gz, 32)
	if (mx >= 12 and mx <= 17) or (mz >= 12 and mz <= 17):
		return 0.0

	# Smoothly blend in gentle faceted low-poly undulation outside the fort & road corridors
	var clear_blend := smoothstep(24.0, 34.0, dist)
	var h_macro := noise.get_noise_2d(wx * 0.032 + 17.0, wz * 0.032 - 11.0)
	var h_facet := noise.get_noise_2d(wx * 0.145, wz * 0.145)
	return (h_macro * 0.24 + h_facet * 0.16) * clear_blend


func _build_faceted_terrain_mesh(coord: Vector2i, origin_x: float, origin_z: float, noise: FastNoiseLite) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 16x16 tiles = 256 quads -> 512 crisp flat-shaded triangles with explicit per-triangle normals & vertex colors!
	for tz in range(TILES_PER_SIDE):
		for tx in range(TILES_PER_SIDE):
			var lx0 := float(tx) * TILE_SIZE
			var lz0 := float(tz) * TILE_SIZE
			var lx1 := lx0 + TILE_SIZE
			var lz1 := lz0 + TILE_SIZE

			var wx0 := origin_x + lx0
			var wz0 := origin_z + lz0
			var wx1 := origin_x + lx1
			var wz1 := origin_z + lz1
			var wcx := (wx0 + wx1) * 0.5
			var wcz := (wz0 + wz1) * 0.5

			var y00 := _sample_terrain_height(wx0, wz0, noise)
			var y10 := _sample_terrain_height(wx1, wz0, noise)
			var y01 := _sample_terrain_height(wx0, wz1, noise)
			var y11 := _sample_terrain_height(wx1, wz1, noise)

			var gx := coord.x * TILES_PER_SIDE + tx
			var gz := coord.y * TILES_PER_SIDE + tz
			var dist := Vector2(wcx, wcz).length()
			var is_road_x := (posmod(gx, 32) == 14 or posmod(gx, 32) == 15) and dist > 28.0
			var is_road_z := (posmod(gz, 32) == 14 or posmod(gz, 32) == 15) and dist > 28.0
			var is_road := is_road_x or is_road_z
			var is_sidewalk := (not is_road) and (
				(posmod(gx, 32) == 13 or posmod(gx, 32) == 16 or posmod(gz, 32) == 13 or posmod(gz, 32) == 16)
				and dist > 28.0
			)
			if is_road:
				y00 = -0.04; y10 = -0.04; y01 = -0.04; y11 = -0.04
			elif is_sidewalk:
				y00 = 0.02; y10 = 0.02; y01 = 0.02; y11 = 0.02

			var v00 := Vector3(lx0, y00, lz0)
			var v10 := Vector3(lx1, y10, lz0)
			var v01 := Vector3(lx0, y01, lz1)
			var v11 := Vector3(lx1, y11, lz1)

			var base_col := _tile_base_color(gx, gz, wcx, wcz, dist, is_road, is_sidewalk, noise)
			# Subtle per-triangle facet tint variation makes flat-shaded triangles pop vividly even on level plains!
			var h1 := _det_hash(gx * 2, gz * 2) * 0.045 - 0.0225
			var h2 := _det_hash(gx * 2 + 1, gz * 2 + 1) * 0.045 - 0.0225
			var col_a := Color(clampf(base_col.r + h1, 0.0, 1.0), clampf(base_col.g + h1, 0.0, 1.0), clampf(base_col.b + h1 * 0.7, 0.0, 1.0))
			var col_b := Color(clampf(base_col.r + h2, 0.0, 1.0), clampf(base_col.g + h2, 0.0, 1.0), clampf(base_col.b + h2 * 0.7, 0.0, 1.0))

			# Alternate quad split diagonals in checkerboard pattern for organic low-poly triangulation
			if ((gx + gz) & 1) == 0:
				_emit_terrain_tri(st, v00, v10, v11, col_a)
				_emit_terrain_tri(st, v00, v11, v01, col_b)
			else:
				_emit_terrain_tri(st, v00, v10, v01, col_a)
				_emit_terrain_tri(st, v10, v11, v01, col_b)

	return st.commit()


func _tile_base_color(gx: int, gz: int, wx: float, wz: float, dist: float, is_road: bool, is_sidewalk: bool, noise: FastNoiseLite) -> Color:
	var j := _det_hash(gx, gz) * 0.036 - 0.018
	if is_road:
		return Color(0.21 + j * 0.5, 0.22 + j * 0.5, 0.25 + j * 0.5)
	if is_sidewalk:
		return Color(0.49 + j * 0.6, 0.50 + j * 0.6, 0.47 + j * 0.6)
	if dist < 27.0:
		if absf(wx) <= 14.5 and absf(wz) <= 14.5:
			# Warm compacted sandstone/earth fort courtyard
			return Color(0.50 + j, 0.41 + j * 0.9, 0.29 + j * 0.7)
		# Lush sun-drenched starter meadow outside walls
		return Color(0.32 + j, 0.48 + j, 0.20 + j * 0.6)

	var n := noise.get_noise_2d(wx * 0.018, wz * 0.018)
	if dist > 75.0 and n < -0.24:
		# Corrupted zombie blight soil
		return Color(0.19 + j, 0.25 + j, 0.18 + j)

	# Rich multi-tone stylized low-poly meadow (emerald -> warm olive -> sunlit sage)
	var tone := clampf((n + 1.0) * 0.5, 0.0, 1.0)
	return Color(
		lerpf(0.26, 0.40, tone) + j,
		lerpf(0.42, 0.54, tone) + j,
		lerpf(0.16, 0.23, tone) + j * 0.6
	)


static func _det_hash(x: int, z: int) -> float:
	var v := sin(float(x) * 127.1 + float(z) * 311.7) * 43758.5453
	return v - floor(v)


static func _emit_terrain_tri(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, col: Color) -> void:
	var n := (v2 - v0).cross(v1 - v0).normalized()
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(v0)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(v1)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(v2)


static func _make_lush_grass_cluster_mesh() -> ArrayMesh:
	# 3 crossed tapered low-poly grass blades per instance -> lush meadow feel in 1 draw call!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var blades: Array[Dictionary] = [
		{"ang": 0.0, "h": 0.54, "w": 0.12, "lean": 0.10, "off": Vector3(0.0, 0.0, 0.0)},
		{"ang": 2.1, "h": 0.44, "w": 0.11, "lean": 0.12, "off": Vector3(0.11, 0.0, 0.06)},
		{"ang": 4.2, "h": 0.48, "w": 0.11, "lean": 0.11, "off": Vector3(-0.09, 0.0, 0.08)},
	]
	for b in blades:
		var ang: float = b["ang"]
		var h: float = b["h"]
		var w: float = b["w"]
		var lean: float = b["lean"]
		var off: Vector3 = b["off"]
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-dir.z, 0.0, dir.x)

		var bl := off - side * w
		var br := off + side * w
		var ml := off - side * (w * 0.55) + Vector3(0.0, h * 0.52, 0.0) + dir * (lean * 0.35)
		var mr := off + side * (w * 0.55) + Vector3(0.0, h * 0.52, 0.0) + dir * (lean * 0.35)
		var tip := off + Vector3(0.0, h, 0.0) + dir * lean

		_emit_terrain_tri(st, bl, br, mr, Color.WHITE)
		_emit_terrain_tri(st, bl, mr, ml, Color.WHITE)
		_emit_terrain_tri(st, ml, mr, tip, Color.WHITE)

	return st.commit()


static func _make_faceted_pebble_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0.03, 0.24, -0.02)
	var ring: Array[Vector3] = [
		Vector3(0.28, 0.02, 0.0),
		Vector3(0.14, 0.04, 0.24),
		Vector3(-0.18, 0.02, 0.22),
		Vector3(-0.26, 0.03, -0.06),
		Vector3(-0.08, 0.02, -0.25),
		Vector3(0.18, 0.03, -0.19),
	]
	for i in range(ring.size()):
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		_emit_terrain_tri(st, top, b, a, Color.WHITE)
	return st.commit()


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
