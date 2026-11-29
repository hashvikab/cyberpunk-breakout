extends CharacterBody2D

@export var patrol_points : Node2D
var points : Array[Node]
var index = 0
var max_index = 0

var move_speed = 350
var patrol_speed = 150
var rotate_speed = 3

var max_health = 100
var health = 100

enum State {
	PATROL,
	CHASE
}
var current_state

func _ready() -> void:
	health = max_health
	current_state = State.PATROL
	points = patrol_points.get_children()
	max_index = points.size() - 1

func _physics_process(delta: float) -> void:
	if global_position.distance_to(points[index].global_position) <= 10:
		index += 1
		if index > max_index:
			index = 0
	if current_state == State.PATROL:
		var direction = (points[index].global_position - global_position).normalized()
		var target_rotation = direction.angle()
		if abs(rotation - target_rotation) > 0.05:
			velocity = Vector2.ZERO
			rotation = rotate_toward(rotation, target_rotation, rotate_speed * delta)
		else:
			rotation = direction.angle()
			velocity = direction * patrol_speed
	elif current_state == State.CHASE:
		current_state = State.PATROL
	
	move_and_slide()
