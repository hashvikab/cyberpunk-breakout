
extends Node2D

var target_radius: float = 55.0
var ring_radius: float = 180.0
var game_active: bool = false


# Update shrinking ring
func update_ring(radius: float):
	ring_radius = radius
	queue_redraw()


# Show or hide circles
func set_game_active(active: bool):
	game_active = active
	queue_redraw()


# POP ANIMATION
func play_pop() -> void:

	var tween = create_tween()

	# Grow quickly
	tween.tween_property(
		self,
		"scale",
		Vector2(1.02, 1.02),
		0.12
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Shrink away
	tween.tween_property(
		self,
		"scale",
		Vector2.ZERO,
		0.12
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	await tween.finished

	# Reset for next circle
	scale = Vector2.ONE
	game_active = false
	queue_redraw()


# DRAW CIRCLES
func _draw():

	if not game_active:
		return

	# target circle
	draw_circle(
		Vector2.ZERO,
		target_radius,
		Color(0.614, 0.048, 1.0, 1.0)
	)

	draw_arc(
		Vector2.ZERO,
		target_radius,
		0,
		TAU,
		100,
		Color(0.413, 0.002, 0.686, 1.0),
		4.0
	)

	# shrinking ring
	draw_arc(
		Vector2.ZERO,
		ring_radius,
		0,
		TAU,
		100,
		Color(0.008, 0.539, 0.693, 1.0),
		5.0
	)
