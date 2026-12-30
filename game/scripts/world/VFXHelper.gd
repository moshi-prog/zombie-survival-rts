extends Node3D
class_name VFXHelper
## Lightweight procedural 3D VFX (tracer beams, AoE shockwave rings, heal/buff pulses)
## that auto-free cleanly without allocating external scenes.


static func spawn_tracer(parent: Node3D, from_pos: Vector3, to_pos: Vector3, color: Color, thickness: float = 0.08, duration: float = 0.12) -> void:
	var diff := to_pos - from_pos
	var dist := diff.length()
	if dist < 0.05:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(thickness, thickness, dist)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = from_pos.lerp(to_pos, 0.5)
	mi.look_at(to_pos, Vector3.UP)

	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.1, 0.1, 1.0), duration)
	tw.tween_callback(mi.queue_free)


static func spawn_ring_burst(parent: Node3D, center: Vector3, max_radius: float, color: Color, duration: float = 0.45) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.78
	torus.outer_radius = 1.0
	torus.rings = 20
	torus.ring_segments = 8

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(center.x, 0.22, center.z)
	mi.scale = Vector3(0.4, 0.25, 0.4)
	parent.add_child(mi)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(max_radius, 0.18, max_radius), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)
