extends CanvasItem

# Sci-fi "reactor lock" visuals. Everything is drawn around this node's origin.

const CYAN := Color(0.1, 0.85, 1.0)
const GREEN := Color(0.2, 1.0, 0.55)
const BLUE := Color(0.15, 0.4, 1.0)
const DARK := Color(0.02, 0.06, 0.14, 0.85)

var target_radius := 55.0
var perfect_range := 5.0
var great_range := 12.0

var ring_radius := 120.0
var spin := 0.0


func setup(target: float, perfect: float, great: float) -> void:
	target_radius = target
	perfect_range = perfect
	great_range = great
	queue_redraw()


func update_ring(radius: float) -> void:
	ring_radius = radius
	queue_redraw()


func set_game_active(active: bool) -> void:
	visible = active
	modulate.a = 1.0
	queue_redraw()


func play_pop() -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.35, 1.35), 0.2)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	await tween.finished


func _process(delta: float) -> void:
	if visible:
		spin += delta
		queue_redraw()


func _draw() -> void:
	var in_perfect := absf(ring_radius - target_radius) <= perfect_range

	# Dark core
	draw_circle(Vector2.ZERO, target_radius - great_range, DARK)
	draw_circle(Vector2.ZERO, 8.0, BLUE)

	# Great zone (faint blue band)
	_ring(target_radius, Color(BLUE, 0.3), great_range * 2.0)

	# Perfect zone (green band, brightens when it's time to tap)
	_ring(target_radius, Color(GREEN, 0.9 if in_perfect else 0.5), perfect_range * 2.0)

	# Rotating targeting brackets
	for i in 4:
		var start := spin * 1.5 + i * TAU / 4.0
		draw_arc(Vector2.ZERO, target_radius - great_range - 6.0,
			start, start + 0.8, 16, CYAN, 3.0, true)

	# Closing ring: soft glow, then sharp line (hidden when radius is 0)
	if ring_radius > 0.0:
		var color := GREEN if in_perfect else CYAN
		_ring(ring_radius, Color(color, 0.15), 14.0)
		_ring(ring_radius, Color(color, 0.4), 7.0)
		_ring(ring_radius, color.lightened(0.5), 2.5)


func _ring(radius: float, color: Color, width: float) -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, color, width, true)
