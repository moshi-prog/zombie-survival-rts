extends Node3D
class_name CloudSystem
## Stylized flat-shaded 3D moving low-poly clouds + atmospheric wind leaves / night fireflies.
## Both systems are 100% GPU-instanced (1 MultiMeshInstance3D draw call each) and wrap seamlessly
## around the camera across the infinite open world.

const CLOUD_COUNT: int = 38
const CLOUD_AREA: float = 240.0
const CLOUD_VELOCITY: Vector2 = Vector2(2.4, 1.35)

const MOTE_COUNT: int = 85
const MOTE_AREA: float = 68.0

var _cloud_mmi: MultiMeshInstance3D
var _cloud_mm: MultiMesh
var _cloud_mat: StandardMaterial3D
var _cloud_offsets: Array[Vector3] = []
var _cloud_scales: Array[Vector3] = []
var _cloud_yaws: Array[float] = []

var _mote_mmi: MultiMeshInstance3D
var _mote_mm: MultiMesh
var _mote_mat: StandardMaterial3D
var _mote_offsets: Array[Vector3] = []
var _mote_phases: Array[float] = []
var _mote_speeds: Array[float] = []

var _camera_rig: RTSCamera = null
var _elapsed: float = 0.0
var _night_factor: float = 0.0


func initialize(cam_rig: RTSCamera) -> void:
	_camera_rig = cam_rig
	_build_clouds()
	_build_wind_motes()


func _build_clouds() -> void:
	var cloud_mesh := _make_lowpoly_cloud_mesh()

	_cloud_mat = StandardMaterial3D.new()
	_cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_cloud_mat.albedo_color = Color(0.98, 0.97, 0.95, 0.92)
	_cloud_mat.roughness = 0.96
	_cloud_mat.metallic = 0.0
	_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloud_mat.emission_enabled = true
	_cloud_mat.emission = Color(0.86, 0.89, 0.95)
	_cloud_mat.emission_energy_multiplier = 0.22

	_cloud_mm = MultiMesh.new()
	_cloud_mm.transform_format = MultiMesh.TRANSFORM_3D
	_cloud_mm.mesh = cloud_mesh
	_cloud_mm.instance_count = CLOUD_COUNT

	var rng := RandomNumberGenerator.new()
	rng.seed = 90421
	for i in range(CLOUD_COUNT):
		var px := rng.randf_range(-CLOUD_AREA * 0.5, CLOUD_AREA * 0.5)
		var pz := rng.randf_range(-CLOUD_AREA * 0.5, CLOUD_AREA * 0.5)
		# Float stylized puffy low-poly clouds cleanly above tall buildings & across the horizon sky
		var py := rng.randf_range(16.0, 26.0)
		_cloud_offsets.append(Vector3(px, py, pz))
		_cloud_scales.append(Vector3(
			rng.randf_range(1.7, 3.3),
			rng.randf_range(0.75, 1.3),
			rng.randf_range(1.4, 2.7)
		))
		_cloud_yaws.append(rng.randf_range(0.0, TAU))

	_cloud_mmi = MultiMeshInstance3D.new()
	_cloud_mmi.name = "MovingCloudsBatch"
	_cloud_mmi.multimesh = _cloud_mm
	_cloud_mmi.material_override = _cloud_mat
	_cloud_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloud_mmi.extra_cull_margin = 120.0
	add_child(_cloud_mmi)


func _build_wind_motes() -> void:
	# Tiny flat-shaded wind-blown leaves (day) that transform into warm glowing fireflies (night!)
	var mote_mesh := _make_diamond_mote_mesh()

	_mote_mat = StandardMaterial3D.new()
	_mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mote_mat.albedo_color = Color(0.84, 0.90, 0.62, 0.78)
	_mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mote_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_mote_mm = MultiMesh.new()
	_mote_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mote_mm.mesh = mote_mesh
	_mote_mm.instance_count = MOTE_COUNT

	var rng := RandomNumberGenerator.new()
	rng.seed = 44177
	for i in range(MOTE_COUNT):
		_mote_offsets.append(Vector3(
			rng.randf_range(-MOTE_AREA * 0.5, MOTE_AREA * 0.5),
			rng.randf_range(0.8, 7.5),
			rng.randf_range(-MOTE_AREA * 0.5, MOTE_AREA * 0.5)
		))
		_mote_phases.append(rng.randf_range(0.0, TAU))
		_mote_speeds.append(rng.randf_range(0.75, 1.45))

	_mote_mmi = MultiMeshInstance3D.new()
	_mote_mmi.name = "AtmosphericWindMotes"
	_mote_mmi.multimesh = _mote_mm
	_mote_mmi.material_override = _mote_mat
	_mote_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mote_mmi.extra_cull_margin = 55.0
	add_child(_mote_mmi)


func set_lighting_state(night_factor: float, dusk_dawn: float) -> void:
	_night_factor = night_factor
	if _cloud_mat != null:
		var day_col := Color(0.98, 0.97, 0.94, 0.88)
		var dusk_col := Color(0.98, 0.72, 0.52, 0.86)
		var night_col := Color(0.16, 0.21, 0.34, 0.58)
		_cloud_mat.albedo_color = day_col.lerp(dusk_col, dusk_dawn * 0.85).lerp(night_col, night_factor)
		_cloud_mat.emission = Color(0.95, 0.93, 0.88).lerp(Color(0.95, 0.56, 0.32), dusk_dawn).lerp(Color(0.14, 0.19, 0.32), night_factor)
		_cloud_mat.emission_energy_multiplier = lerpf(0.24, 0.08, night_factor)
	if _mote_mat != null:
		# Soft sunlit wind leaves/pollen during day -> glowing warm golden fireflies at night!
		var day_mote := Color(0.86, 0.93, 0.64, 0.62)
		var dusk_mote := Color(1.0, 0.82, 0.45, 0.78)
		var night_mote := Color(1.35, 1.15, 0.45, 0.88) # HDR > 1.0 triggers subtle glow bloom!
		_mote_mat.albedo_color = day_mote.lerp(dusk_mote, dusk_dawn * 0.8).lerp(night_mote, night_factor)


func _process(delta: float) -> void:
	if _cloud_mm == null:
		return
	_elapsed += delta
	var anchor := Vector3.ZERO
	if _camera_rig != null and is_instance_valid(_camera_rig):
		anchor = _camera_rig.global_position

	var half_c := CLOUD_AREA * 0.5
	var drift_x := CLOUD_VELOCITY.x * _elapsed
	var drift_z := CLOUD_VELOCITY.y * _elapsed

	for i in range(CLOUD_COUNT):
		var base := _cloud_offsets[i]
		var wx := wrapf(base.x + drift_x - anchor.x, -half_c, half_c) + anchor.x
		var wz := wrapf(base.z + drift_z - anchor.z, -half_c, half_c) + anchor.z
		var wy := base.y + sin(_elapsed * 0.35 + float(i)) * 0.45
		var b := Basis(Vector3.UP, _cloud_yaws[i]).scaled(_cloud_scales[i])
		_cloud_mm.set_instance_transform(i, Transform3D(b, Vector3(wx, wy, wz)))

	var half_m := MOTE_AREA * 0.5
	var wind_x := CLOUD_VELOCITY.x * 1.45 * _elapsed
	var wind_z := CLOUD_VELOCITY.y * 1.45 * _elapsed
	for i in range(MOTE_COUNT):
		var mb := _mote_offsets[i]
		var ph := _mote_phases[i]
		var sp := _mote_speeds[i]
		var mx := wrapf(mb.x + wind_x * sp - anchor.x, -half_m, half_m) + anchor.x
		var mz := wrapf(mb.z + wind_z * sp - anchor.z, -half_m, half_m) + anchor.z
		var my := mb.y + sin(_elapsed * 1.8 * sp + ph) * 0.65
		var rot := Basis(Vector3(0.4, 1.0, 0.3).normalized(), _elapsed * 2.4 * sp + ph)
		var pulse := 0.85 + 0.35 * sin(_elapsed * 3.1 + ph)
		_mote_mm.set_instance_transform(i, Transform3D(rot.scaled(Vector3.ONE * pulse), Vector3(mx, my, mz)))


static func _make_lowpoly_cloud_mesh() -> ArrayMesh:
	# Build a multi-puff stylized flat-shaded low-poly cloud cluster with crisp flat face normals
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var puffs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.35, 0.0), "rad": Vector3(2.8, 1.45, 2.2)},
		{"pos": Vector3(-2.3, 0.05, 0.3), "rad": Vector3(2.1, 1.15, 1.8)},
		{"pos": Vector3(2.4, 0.12, -0.2), "rad": Vector3(2.2, 1.15, 1.75)},
		{"pos": Vector3(-0.9, 0.85, -0.5), "rad": Vector3(1.65, 1.05, 1.45)},
		{"pos": Vector3(1.1, 0.72, 0.65), "rad": Vector3(1.55, 0.95, 1.35)},
	]

	for puff in puffs:
		var center: Vector3 = puff["pos"]
		var rad: Vector3 = puff["rad"]
		_append_faceted_octa_puff(st, center, rad)

	return st.commit()


static func _append_faceted_octa_puff(st: SurfaceTool, center: Vector3, rad: Vector3) -> void:
	# Low-poly 12-vertex beveled icosahedron/octahedron puff with flat underside & crisp facet normals
	var rings := 3
	var segs := 6
	var pts: Array[Vector3] = []
	var top := center + Vector3(0.0, rad.y, 0.0)
	var bot := center + Vector3(0.0, -rad.y * 0.42, 0.0) # Flat stylized cloud belly!

	for r in range(rings):
		var lat := lerpf(0.28, 0.78, float(r) / float(rings - 1)) * PI
		var y_fac := cos(lat)
		if y_fac < 0.0:
			y_fac *= 0.45
		var ring_r := sin(lat)
		for s in range(segs):
			var ang := (float(s) + (0.5 if r % 2 == 1 else 0.0)) * (TAU / float(segs))
			pts.append(center + Vector3(cos(ang) * ring_r * rad.x, y_fac * rad.y, sin(ang) * ring_r * rad.z))

	# Top cap
	for s in range(segs):
		var a := pts[s]
		var b := pts[(s + 1) % segs]
		_emit_flat_tri(st, top, b, a)
	# Middle bands
	for r in range(rings - 1):
		for s in range(segs):
			var i0 := r * segs + s
			var i1 := r * segs + ((s + 1) % segs)
			var j0 := (r + 1) * segs + s
			var j1 := (r + 1) * segs + ((s + 1) % segs)
			_emit_flat_tri(st, pts[i0], pts[i1], pts[j0])
			_emit_flat_tri(st, pts[i1], pts[j1], pts[j0])
	# Bottom cap
	var last_off := (rings - 1) * segs
	for s in range(segs):
		var a := pts[last_off + s]
		var b := pts[last_off + ((s + 1) % segs)]
		_emit_flat_tri(st, bot, a, b)


static func _make_diamond_mote_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(0.0, 0.0, -0.14)
	var b := Vector3(0.09, 0.0, 0.0)
	var c := Vector3(0.0, 0.0, 0.14)
	var d := Vector3(-0.09, 0.0, 0.0)
	_emit_flat_tri(st, a, b, c)
	_emit_flat_tri(st, a, c, d)
	return st.commit()


static func _emit_flat_tri(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3) -> void:
	var n := (v2 - v0).cross(v1 - v0).normalized()
	st.set_normal(n)
	st.add_vertex(v0)
	st.set_normal(n)
	st.add_vertex(v1)
	st.set_normal(n)
	st.add_vertex(v2)
