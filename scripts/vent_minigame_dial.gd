
extends Control

signal dial_completed

@export var level: int = 1
@export var needle_speed: float = 2.5
@export var target_width: float = 0.5


var arc_start = TAU/4 + 0.6
var arc_end = 5*TAU/4 - 0.6

var target_angles: Array[float] = []
var targets_count = 0
var needle_angle = arc_start
var running = false

var dial_center = global_position
var dial_radius: float = 70.0

func start_dial():
	global_position += Vector2(randf_range(-50.0, 50.0), randf_range(-50.0, 50.0))
	self.visible = true
	
	var min_separation = target_width + 0.3
	for i in range(level):
		var attempts = 0
		var new_angle = randf_range(arc_start + target_width, TAU - target_width)
		var valid = false
		while not valid and attempts < 100:
			valid = true
			for existing_angle in target_angles:
				var diff = absf(wrapf(new_angle - existing_angle + PI, 0.0, TAU) - PI)
				if diff < min_separation:
					valid = false
					break
			if not valid:
				new_angle = randf_range(arc_start + target_width, TAU - target_width)
				attempts += 1
		
		target_angles.append(new_angle)
	
	needle_angle = arc_start
	
	await get_tree().create_timer(1.0).timeout
	running = true
	queue_redraw()

func _process(delta):
	if not running:
		return
	
	# update the needle angle
	needle_angle = needle_angle + needle_speed * delta
	
	queue_redraw()

func _draw() -> void:
	# outer circle
	draw_arc(dial_center, dial_radius, arc_start, arc_end, 100, Color.WHITE, 10.0, true)
	
	# success zone
	for angle in target_angles:
		var start_angle = angle - target_width / 2.0
		var end_angle = angle + target_width / 2.0
		draw_arc(dial_center, dial_radius, start_angle, end_angle, 50, Color.GREEN, 12.0, true)
	
	# Calculate the needle endpoint
	var needle_end = dial_center + Vector2(cos(needle_angle), sin(needle_angle)) * dial_radius
	if needle_angle > arc_end:
		finish_minigame(false)
	
	# Draw the needle
	draw_line(dial_center, needle_end, Color.RED, 4.0, true)
	
	# Draw the center pivot
	draw_circle(dial_center, 5.0, Color.WHITE)

func _unhandled_input(event: InputEvent) -> void:
	if not running:
		return
	
	if event.is_action_pressed("skill_check"):
		check_skill()

func check_skill():
	for angle in target_angles:
		var difference = absf(wrapf(needle_angle - angle + PI, 0.0, TAU) - PI)
		if difference <= target_width / 2.0:
			targets_count += 1
			target_angles.erase(angle)
			if targets_count == level:
				finish_minigame(true)
			return
	
	finish_minigame(false)

func finish_minigame(success):
	running = false
	dial_completed.emit(success)
	self.visible = false
