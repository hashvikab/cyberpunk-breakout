extends TileMapLayer

@export var generate_perimeter_only: bool = true
@export var collision_layer: int = 1
@export var collision_mask: int = 0

var _collision_body: StaticBody2D

func _ready() -> void:
	rebuild_collision()

func rebuild_collision() -> void:
	if is_instance_valid(_collision_body):
		_collision_body.queue_free()

	_collision_body = StaticBody2D.new()
	_collision_body.name = "GeneratedTileCollision"
	_collision_body.collision_layer = collision_layer
	_collision_body.collision_mask = collision_mask
	add_child(_collision_body)

	var tile_size: Vector2 = Vector2(tile_set.tile_size) if tile_set else Vector2(32, 16)
	var half_w := tile_size.x * 0.5
	var half_h := tile_size.y * 0.5

	# Isometric diamond vertices relative to cell center
	var diamond := PackedVector2Array([
		Vector2(0.0, -half_h),
		Vector2(half_w, 0.0),
		Vector2(0.0, half_h),
		Vector2(-half_w, 0.0),
	])

	var used_cells := get_used_cells()
	for cell: Vector2i in used_cells:
		if generate_perimeter_only and not _is_border_cell(cell):
			continue

		var poly := CollisionPolygon2D.new()
		poly.polygon = diamond
		poly.position = map_to_local(cell)
		_collision_body.add_child(poly)

func _is_border_cell(cell: Vector2i) -> bool:
	for neighbor: Vector2i in get_surrounding_cells(cell):
		if get_cell_source_id(neighbor) == -1:
			return true
	return false
