extends Node3D
class_name ResourceNode
## Harvestable open-world Wood (overgrown trees) or Scrap (wrecked cars / supply crates) node.
## Workers right-click to harvest loads and haul them back to the nearest Command HQ.

signal depleted(node: ResourceNode)

enum Kind { WOOD, SCRAP }

var kind: Kind = Kind.WOOD
var remaining: int = 120
var max_amount: int = 120
var chunk_coord: Vector2i = Vector2i.ZERO
var tile_key: String = ""
var is_depleted: bool = false


func setup(p_kind: Kind, model_id: String, p_amount: int, p_chunk: Vector2i, p_tile_key: String, rot_steps: int) -> void:
	kind = p_kind
	remaining = p_amount
	max_amount = p_amount
	chunk_coord = p_chunk
	tile_key = p_tile_key
	name = "%sNode_%s" % ["Wood" if kind == Kind.WOOD else "Scrap", p_tile_key]

	var inst := AssetCatalog.instantiate_model(model_id, 138.0, true)
	if inst != null:
		inst.rotation.y = float(rot_steps) * (PI * 0.5)
		add_child(inst)


func harvest(amount: int) -> int:
	if is_depleted:
		return 0
	var taken := mini(amount, remaining)
	remaining -= taken
	if remaining <= 0:
		is_depleted = true
		depleted.emit(self)
		queue_free()
	else:
		# Subtle shrink feedback as tree/wreck gets salvaged
		var ratio := clampf(0.65 + 0.35 * (float(remaining) / float(maxi(1, max_amount))), 0.65, 1.0)
		scale = Vector3.ONE * ratio
	return taken
