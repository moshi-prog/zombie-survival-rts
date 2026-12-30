extends RefCounted
class_name SpatialHash
## Lightweight 2D XZ spatial hash grid (from `game-ai` & `performance-optimization` skills).
## Turns O(n^2) squad/horde separation and nearby-unit lookups into O(1) cell queries.

var cell_size: float = 3.5
var _buckets: Dictionary = {} # Vector2i -> Array[UnitEntity]


func _init(p_cell_size: float = 3.5) -> void:
	cell_size = p_cell_size


func clear() -> void:
	_buckets.clear()


func rebuild(units_a: Array, units_b: Array) -> void:
	_buckets.clear()
	for u_any in units_a:
		var u := u_any as UnitEntity
		if is_instance_valid(u) and not u.is_dead and not u.is_seated:
			insert(u)
	for u_any in units_b:
		var u := u_any as UnitEntity
		if is_instance_valid(u) and not u.is_dead and not u.is_seated:
			insert(u)


func insert(u: UnitEntity) -> void:
	var key := _pos_to_key(u.global_position)
	if not _buckets.has(key):
		_buckets[key] = []
	(_buckets[key] as Array).append(u)


func compute_separation(u: UnitEntity, min_dist: float = 1.45) -> Vector3:
	var pos := u.global_position
	var key := _pos_to_key(pos)
	var min_dist_sq := min_dist * min_dist
	var push := Vector3.ZERO
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var nk := Vector2i(key.x + dx, key.y + dz)
			if not _buckets.has(nk):
				continue
			for other_any in _buckets[nk]:
				var other := other_any as UnitEntity
				if other == u or not is_instance_valid(other) or other.is_dead:
					continue
				var diff := pos - other.global_position
				diff.y = 0.0
				var d_sq := diff.length_squared()
				if d_sq > 0.0001 and d_sq < min_dist_sq:
					var d := sqrt(d_sq)
					var weight := (min_dist - d) / min_dist
					push += (diff / d) * weight
				elif d_sq <= 0.0001:
					# Break exact overlap deterministically using instance IDs
					var ang := float(u.get_instance_id() % 360) * 0.017453
					push += Vector3(cos(ang), 0.0, sin(ang)) * 0.5
	return push


func _pos_to_key(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / cell_size)), int(floor(p.z / cell_size)))
