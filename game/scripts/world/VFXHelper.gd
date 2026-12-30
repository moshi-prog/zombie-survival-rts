extends Node3D
class_name VFXHelper
## Pooled lightweight 3D VFX + Floating 3D Damage/Resource Popups
## (incorporating `performance-optimization` object pooling & `game-feel` number pops).

static var _shared_box_mesh: BoxMesh = null
static var _shared_torus_mesh: TorusMesh = null


static func _ensure_meshes() -> void:
	if _shared_box_mesh == null:
		_shared_box_mesh = BoxMesh.new()
		_shared_box_mesh.size = Vector3(1.0, 1.0, 1.0)
	if _shared_torus_mesh == null:
		_shared_torus_mesh = TorusMesh.new()
		_shared_torus_mesh.inner_radius = 0.78
		_shared_torus_mesh.outer_radius = 1.0
		_shared_torus_mesh.rings = 18
		_shared_torus_mesh.ring_segments = 8


static func clear_static_caches() -> void:
	_shared_box_mesh = null
	_shared_torus_mesh = null


static func spawn_tracer(parent: Node3D, from_pos: Vector3, to_pos: Vector3, color: Color, thickness: float = 0.08, duration: float = 0.12) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var diff := to_pos - from_pos
	var dist := diff.length()
	if dist < 0.05:
		return
	_ensure_meshes()

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var mi := MeshInstance3D.new()
	mi.mesh = _shared_box_mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = from_pos.lerp(to_pos, 0.5)
	if absf(diff.normalized().dot(Vector3.UP)) < 0.99:
		mi.look_at(to_pos, Vector3.UP)
	mi.scale = Vector3(thickness, thickness, dist)

	var tw := mi.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(mi, "scale", Vector3(thickness * 0.12, thickness * 0.12, dist), duration)
	tw.tween_callback(mi.queue_free)


static func spawn_ring_burst(parent: Node3D, center: Vector3, max_radius: float, color: Color, duration: float = 0.45) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_meshes()

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var mi := MeshInstance3D.new()
	mi.mesh = _shared_torus_mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(center.x, 0.22, center.z)
	mi.scale = Vector3(0.4, 0.25, 0.4)
	parent.add_child(mi)

	var tw := mi.create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(max_radius, 0.18, max_radius), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


static func spawn_floating_text(parent: Node3D, world_pos: Vector3, text: String, color: Color, font_size: int = 34) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = font_size
	lbl.outline_size = 6
	lbl.modulate = color
	lbl.outline_modulate = Color(0.05, 0.06, 0.08, 0.9)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = world_pos + Vector3(randf_range(-0.4, 0.4), 2.3, randf_range(-0.4, 0.4))
	lbl.scale = Vector3(0.4, 0.4, 0.4)
	parent.add_child(lbl)

	var tw := lbl.create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y + 1.8, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(0.50)
	tw.chain().tween_callback(lbl.queue_free)
