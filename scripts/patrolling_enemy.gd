extends CharacterBody2D

@onready var attack_area = $attack_range
@onready var eyes = $eyes
@onready var rays = $eyes/rays
@onready var animator  = $AnimatedSprite2D

var walk_animations = [
	"left_walk",  # flipped to make right walk 
	"down_left_walk", # flipped to make down right walk
	"down_walk",
	"down_left_walk",
	"left_walk",
	"up_left_walk",
	"up_walk",
	"up_left_walk" # flipped to make up right walk
]

@export var patrol_points : Node2D
var points : Array[Node]
var index = 0
var max_index = 0

var move_speed = 200
var patrol_speed = 150
var rotate_speed = 3

var max_health = 100.0
@export var health = 100.0

var players_in_attack_range : Array[Node]
var can_attack = true
var attack_range = 20
var attack_time = 1.0
var attack_timer = 0.0
var attack_damage = 20
var attack_target: Node2D = null
var attack_rotate_speed = 10.0


var players_in_range : Array[Node] = []
var visible_player: Node = null

var last_location
var search_time = 5.0
var search_timer = 0.0

var stun_duration = 2.0
var stun_timer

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
@export var current_state = State.PATROL

func _ready() -> void:
	health = max_health
	current_state = State.PATROL
	points = patrol_points.get_children()
	max_index = points.size() - 1
	stun_timer = stun_duration
	rays.visible = false
	var direction = (points[index].global_position - global_position).normalized()
	eyes.rotation = direction.angle()

func _physics_process(delta):
	# animation
	if current_state != State.STUNNED:
		var direction_index = wrapi(roundi(eyes.rotation / (TAU / 8.0)), 0, 8)
		var walk_animation = walk_animations[direction_index]
		if animator.animation != walk_animation or not animator.is_playing():
			animator.play(walk_animation)
		animator.flip_h = direction_index <= 1 or direction_index == 7
		if current_state == State.ATTACK:
			# add attack animation here
			animator.pause()
	else:
		animator.pause()
	
	if not multiplayer.is_server():
		return
	
	if not players_in_range.is_empty():
		if rays.visible == false:
			rays.visible = true
			for ray in rays.get_children():
				ray.enabled = true
	else:
		if rays.visible == true:
			rays.visible = false
			for ray in rays.get_children():
				ray.enabled = false
	
	visible_player = null
	if current_state != State.STUNNED and current_state != State.ATTACK and rays.visible:
		var nearest_distance = INF
		for ray in rays.get_children():
			if ray.is_colliding():
				var body = ray.get_collider()
				if body.is_in_group("Players"):
					var distance = global_position.distance_to(body.global_position)
					if distance < nearest_distance:
						nearest_distance = distance
						visible_player = body
						last_location = visible_player.global_position
		if visible_player != null:
			current_state = State.CHASE
	
	#state beheaviours
	if current_state == State.PATROL:
		if global_position.distance_to(points[index].global_position) <= 10:
			index += 1
			if index > max_index:
				index = 0
		var direction = (points[index].global_position - global_position).normalized()
		if abs(angle_difference(eyes.rotation, direction.angle())) > 0.01:
			eyes.rotation = rotate_toward(eyes.rotation, direction.angle(), rotate_speed * delta)
			velocity = Vector2.ZERO
		else:
			velocity = direction * patrol_speed
	
	elif current_state == State.CHASE:
		if visible_player != null and players_in_attack_range.has(visible_player):
			attack_target = visible_player
			current_state = State.ATTACK
			attack_timer = 0
			return
		
		if visible_player == null:
			current_state = State.SEARCH
			search_timer = 0
			return
		
		var target_position = visible_player.global_position
		
		var direction = (target_position - global_position).normalized()
		velocity = direction * move_speed
		
		if abs(angle_difference(eyes.rotation, direction.angle())) > 0.01:
			eyes.rotation = rotate_toward(eyes.rotation, direction.angle(), rotate_speed * delta)
			
		last_location = target_position
	
	elif current_state == State.ATTACK:
		velocity = Vector2.ZERO
		attack_timer += delta
		
		if is_instance_valid(attack_target):
			var target_angle = (attack_target.global_position - global_position).angle()
			eyes.rotation = rotate_toward(eyes.rotation, target_angle, attack_rotate_speed * delta)
			last_location = attack_target.global_position
		
		if can_attack and attack_timer >= 0.2:
			attack()
			can_attack = false
		
		if attack_timer >= attack_time:
			can_attack = true
			attack_timer = 0
			current_state = State.CHASE
	
	elif current_state == State.SEARCH:
		var direction = (last_location - global_position).normalized()
		if global_position.distance_to(last_location) > 10:
			velocity = direction * move_speed
			if abs(angle_difference(eyes.rotation, direction.angle())) > 0.01:
				eyes.rotation = rotate_toward(eyes.rotation, direction.angle(), rotate_speed * delta)
		else:
			velocity = Vector2.ZERO
			eyes.rotation += rotate_speed * delta
		
		search_timer += delta
		if search_timer >= search_time:
			current_state = State.PATROL
			search_timer = 0
	
	elif current_state == State.STUNNED:
		velocity = Vector2.ZERO
		stun_timer -= delta
		if stun_timer <= 0:
			current_state = State.PATROL
	
	elif current_state == State.DIVERTED:
		velocity = force_direction * patrol_speed
		if abs(angle_difference(eyes.rotation, force_direction.angle())) > 0.01:
			eyes.rotation = rotate_toward(eyes.rotation, force_direction.angle(), rotate_speed * delta)
		force_duration -= delta
		if force_duration <= 0:
			current_state = State.PATROL
	
	move_and_slide()

func stun(time):
	if not multiplayer.is_server():
		return
	stun_duration = time
	stun_timer = stun_duration
	current_state = State.STUNNED

func attack():
	for player in players_in_attack_range:
		player.take_damage(attack_damage)

@rpc("any_peer", "call_local", "reliable")
func take_damage(damage):
	if not multiplayer.is_server():
		return
	
	stun(0.25)
	health -= damage
	if health <= 0:
		death.rpc()

@rpc("authority", "call_local", "reliable")
func death():
	queue_free()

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
		if not attack_area.monitoring: attack_area.monitoring = true
		if not players_in_range.has(body):
			players_in_range.append(body)

func _on_detection_range_body_exited(body: Node2D) -> void:
	if body.is_in_group("Players"):
		players_in_range.erase(body)
		if players_in_range.is_empty():
			attack_area.monitoring = false

func _on_attack_range_body_entered(body: Node2D) -> void:
	if body.is_in_group("Players"):
		if not players_in_attack_range.has(body):
			players_in_attack_range.append(body)

func _on_attack_range_body_exited(body: Node2D) -> void:
	if body.is_in_group("Players"):
		players_in_attack_range.erase(body)
