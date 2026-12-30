extends Node3D
class_name InfiniteWorldManager
## Streams deterministic 64m × 64m open-world chunks around the RTSCamera and
## applies View Frustum Culling so off-camera chunks behind the camera are skipped
## by the renderer while modified chunk deltas persist across infinite exploration.

@export var load_radius_chunks: int = 2 # 5×5 = 25 active candidate chunks (320m × 320m)
@export var unload_radius_chunks: int = 3 # Unload beyond 3 chunks so RAM stays flat forever

var rts_camera: RTSCamera = null
var _chunks: Dictionary = {} # Vector2i -> WorldChunk
var _chunk_deltas: Dictionary = {} # Vector2i -> Dictionary (player modifications only!)
var _noise: FastNoiseLite = null
var _night_factor: float = 0.0

# Live telemetry for F3 debug overlay
var current_camera_chunk: Vector2i = Vector2i.ZERO
var loaded_chunk_count: int = 0
var visible_chunk_count: int = 0
var culled_chunk_count: int = 0


func initialize(cam: RTSCamera, seed_val: int) -> void:
	rts_camera = cam
	_noise = FastNoiseLite.new()
	_noise.seed = seed_val
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.55
	_update_chunks(true)


func _process(_delta: float) -> void:
	if rts_camera == null or _noise == null:
		return
	_update_chunks(false)


func set_night_light_factor(factor: float) -> void:
	_night_factor = factor
	for chunk in _chunks.values():
		(chunk as WorldChunk).set_night_light_factor(factor)


func record_tile_modification(world_pos: Vector3, payload: Variant) -> void:
	var c := world_to_chunk(world_pos)
	if not _chunk_deltas.has(c):
		_chunk_deltas[c] = {}
	var local_x := int(floor((world_pos.x - float(c.x) * WorldChunk.CHUNK_WORLD_SIZE) / WorldChunk.TILE_SIZE))
	var local_z := int(floor((world_pos.z - float(c.y) * WorldChunk.CHUNK_WORLD_SIZE) / WorldChunk.TILE_SIZE))
	_chunk_deltas[c]["%d,%d" % [local_x, local_z]] = payload


func record_chunk_tile_cleared(c: Vector2i, tile_key: String) -> void:
	if not _chunk_deltas.has(c):
		_chunk_deltas[c] = {}
	_chunk_deltas[c][tile_key] = "cleared"


func find_resource_near(world_pos: Vector3, max_dist: float = 4.0, prefer_kind: int = -1) -> ResourceNode:
	var best: ResourceNode = null
	var best_d := max_dist
	for chunk_any in _chunks.values():
		var chunk := chunk_any as WorldChunk
		if not chunk.visible:
			continue
		for rn in chunk.resource_nodes:
			if not is_instance_valid(rn) or rn.is_depleted:
				continue
			if prefer_kind >= 0 and int(rn.kind) != prefer_kind:
				continue
			var d := Vector2(rn.global_position.x - world_pos.x, rn.global_position.z - world_pos.z).length()
			if d < best_d:
				best_d = d
				best = rn
	return best


func serialize_deltas() -> Dictionary:
	var out: Dictionary = {}
	for c in _chunk_deltas.keys():
		out["%d,%d" % [c.x, c.y]] = _chunk_deltas[c]
	return out


func load_deltas(data: Dictionary) -> void:
	_chunk_deltas.clear()
	for k in data.keys():
		var parts := String(k).split(",")
		if parts.size() == 2:
			_chunk_deltas[Vector2i(int(parts[0]), int(parts[1]))] = data[k]
	# Rebuild loaded chunks cleanly with restored deltas
	for ch in _chunks.values():
		(ch as WorldChunk).queue_free()
	_chunks.clear()
	_update_chunks(true)


func world_to_chunk(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		int(floor(world_pos.x / WorldChunk.CHUNK_WORLD_SIZE)),
		int(floor(world_pos.z / WorldChunk.CHUNK_WORLD_SIZE))
	)


func _update_chunks(build_all_immediately: bool) -> void:
	var cam_pos := rts_camera.global_position
	current_camera_chunk = world_to_chunk(cam_pos)

	# 1. Stream in missing chunks within load_radius (throttle to 2 chunks/frame during panning to eliminate stutter)
	var spawned_this_frame := 0
	var max_per_frame := 99 if build_all_immediately else 2
	for dz in range(-load_radius_chunks, load_radius_chunks + 1):
		for dx in range(-load_radius_chunks, load_radius_chunks + 1):
			var coord := current_camera_chunk + Vector2i(dx, dz)
			if not _chunks.has(coord):
				if spawned_this_frame >= max_per_frame:
					continue
				var chunk := WorldChunk.new()
				chunk.on_resource_depleted = record_chunk_tile_cleared
				var deltas: Dictionary = _chunk_deltas.get(coord, {})
				chunk.build_chunk(coord, GameState.world_seed, _noise, deltas)
				chunk.set_night_light_factor(_night_factor)
				add_child(chunk)
				_chunks[coord] = chunk
				spawned_this_frame += 1

	# 2. Unload distant chunks beyond unload_radius (keeps RAM constant no matter how far player explores!)
	var to_unload: Array[Vector2i] = []
	for coord in _chunks.keys():
		var diff: Vector2i = coord - current_camera_chunk
		if maxi(absi(diff.x), absi(diff.y)) > unload_radius_chunks:
			to_unload.append(coord)
	for coord in to_unload:
		var old_chunk: WorldChunk = _chunks[coord]
		old_chunk.queue_free()
		_chunks.erase(coord)

	# 3. View Frustum Culling pass (hide chunks outside the camera's view pyramid!)
	var vis := 0
	var culled := 0
	for coord in _chunks.keys():
		var chunk: WorldChunk = _chunks[coord]
		# Keep the camera's immediate chunk visible, frustum-cull all surrounding chunks
		var is_center: bool = (coord == current_camera_chunk)
		var in_view := is_center or rts_camera.is_aabb_in_frustum(chunk.world_aabb)
		chunk.visible = in_view
		if in_view:
			vis += 1
		else:
			culled += 1

	loaded_chunk_count = _chunks.size()
	visible_chunk_count = vis
	culled_chunk_count = culled
