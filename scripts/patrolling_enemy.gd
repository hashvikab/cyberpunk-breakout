extends CharacterBody2D

@onready var attack_area = $attack_range
@onready var inner_detection_area = $inner_detection_range

@export var patrol_points : Node2D
var points : Array[Node]
var index = 0
var max_index = 0

var move_speed = 200
var patrol_speed = 150
var rotate_speed = 3

var max_health = 100
var health = 100
var attack_damage = 20

var attack_range = 20
var players_in_attack_range : Array[Node]
var attack_time = 1.0
var attack_timer = 0.0
var can_attack = true

var players_in_range : Array[Node] = []
var player_in_inner_range : Node = null

var last_location
var stun_duration = 2.0
var stun_timer
var stunned = false
var force_direction
var force_duration

enum State {
	PATROL,
	CHASE,
	ATTACK,
	SEARCH,
	STUNNED,
	DIVERTED
}
var current_state

func _ready() -> void:
	health = max_health
	current_state = State.PATROL
	points = patrol_points.get_children()
	max_index = points.size() - 1
	stun_timer = stun_duration

func _physics_process(delta):
	if not multiplayer.is_server():
		return
	
	if global_position.distance_to(points[index].global_position) <= 10:
		index += 1
		if index > max_index:
			index = 0
	
	if !stunned and current_state != State.ATTACK and !players_in_range.is_empty():
		current_state = State.CHASE
	
	#state beheaviours
	if current_state == State.PATROL:
		var direction = (points[index].global_position - global_position).normalized()
		var target_rotation = direction.angle()
		if abs(rotation - target_rotation) > 0.05:
			velocity = Vector2.ZERO
			rotation = rotate_toward(rotation, target_rotation, rotate_speed * delta)
		else:
			rotation = target_rotation
			velocity = direction * patrol_speed
	
	elif current_state == State.CHASE:
		if !players_in_attack_range.is_empty():
			current_state = State.ATTACK
			attack_timer = 0
		
		var target_position
		if !players_in_range.is_empty():
			target_position = players_in_range[0].global_position
		else:
			current_state = State.SEARCH
			return
		if player_in_inner_range != null:
			target_position = player_in_inner_range.global_position
		var direction = (target_position - global_position).normalized()
		var target_rotation = direction.angle()
		if abs(rotation - target_rotation) > 0.05:
			rotation = rotate_toward(rotation, target_rotation, rotate_speed * delta)
		else:
			rotation = target_rotation
		velocity = direction * move_speed
		last_location = target_position
	
	elif current_state == State.ATTACK:
		velocity = Vector2.ZERO
		attack_timer += delta
		
		if can_attack and attack_timer >= 0.2:
			attack()
			can_attack = false
		
		if attack_timer >= attack_time:
			can_attack = true
			attack_timer = 0
			current_state = State.CHASE
	
	elif current_state == State.SEARCH:
		var direction = (last_location - global_position).normalized()
		var target_rotation = direction.angle()
		if global_position.distance_to(last_location) > 10:
			if abs(rotation - target_rotation) > 0.05:
				rotation = rotate_toward(rotation, target_rotation, rotate_speed * delta)
			else:
				rotation = target_rotation
			velocity = direction * move_speed
		else:
			#implement random looking around for searching
			
			#temp fail safe
			current_state = State.PATROL
	
	elif current_state == State.STUNNED:
		velocity = Vector2.ZERO
		stun_timer -= delta
		if stun_timer <= 0:
			current_state = State.PATROL
			stunned = false
	
	elif current_state == State.DIVERTED:
		var target_angle = force_direction.angle()
		velocity = force_direction * patrol_speed
		rotation = rotate_toward(rotation, target_angle, rotate_speed * delta)
		force_duration -= delta
		if force_duration <= 0:
			current_state = State.PATROL
	
	move_and_slide()

func stun(time):
	if not multiplayer.is_server():
		return
	stunned = true
	stun_duration = time
	stun_timer = stun_duration
	current_state = State.STUNNED

func attack():
	for player in players_in_attack_range:
		player.take_damage(attack_damage)

@rpc("any_peer", "call_local", "reliable")
func divert(direction: Vector2, duration: float):
	if not multiplayer.is_server():
		return
	
	if current_state != State.PATROL:
		return
	
	force_direction = direction
	force_duration = duration
	current_state = State.DIVERTED

func _on_detection_range_body_entered(body: Node2D) -> void:
	if body.is_in_group("Players"):
		if !inner_detection_area.monitoring: inner_detection_area.monitoring = true
		if !attack_area.monitoring: attack_area.monitoring = true
		if not players_in_range.has(body):
			players_in_range.append(body)

func _on_detection_range_body_exited(body: Node2D) -> void:
	if body.is_in_group("Players"):
		players_in_range.erase(body)
		if players_in_range.is_empty():
			inner_detection_area.monitoring = false
			attack_area.monitoring = false

func _on_inner_detection_range_body_entered(body: Node2D) -> void:
	if player_in_inner_range == null and body.is_in_group("Players"):
		player_in_inner_range = body

func _on_inner_detection_range_body_exited(body: Node2D) -> void:
	if body.is_in_group("Players") and player_in_inner_range == body:
		player_in_inner_range = null

func _on_attack_range_body_entered(body: Node2D) -> void:
	if body.is_in_group("Players"):
		if not players_in_attack_range.has(body):
			players_in_attack_range.append(body)

func _on_attack_range_body_exited(body: Node2D) -> void:
	if body.is_in_group("Players"):
		players_in_attack_range.erase(body)
