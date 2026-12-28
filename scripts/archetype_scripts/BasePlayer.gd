# master script for all player scripts
# code for movement, health, multiplayer authority, death, etc

class_name BasePlayer
extends CharacterBody2D

signal health_changed

var game_over_scene = preload("res://scenes/UI/game_over_scene.tscn")
var player_type: String

@onready var interaction_area: Area2D = $interaction_area
@onready var animator = $AnimatedSprite2D

@export var max_health = 100.0
@export var health = 0.0

@export var direction: Vector2 = Vector2.ZERO

var walk_animations = {
	Vector2(1, 0): "left_walk",
	Vector2(-1, 0): "left_walk",
	Vector2(0, -1): "up_walk",
	Vector2(0, 1): "down_walk",
	# diagonals...
	Vector2(1, 1): "down_left_walk",
	Vector2(-1, 1): "down_left_walk",
	Vector2(1, -1): "up_left_walk",
	Vector2(-1, -1): "up_left_walk"
}

var speed = 300.0

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func _ready() -> void:
	if is_multiplayer_authority():
		$Camera2D.enabled = true

func _physics_process(_delta: float) -> void:
	if direction != Vector2.ZERO:
		var walk_animation = walk_animations[direction]
		if animator.animation != walk_animation or not animator.is_playing():
			animator.play(walk_animation)
		if direction.x == 1:
			if animator.flip_h != true:
				animator.flip_h = true
		elif animator.flip_h != false:
			animator.flip_h = false
	else:
		animator.pause()
	
	if not is_multiplayer_authority():
		return
	
	var input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down").round()
	direction = input
	
	velocity =  input.normalized() * speed

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return
	
	if event.is_action_pressed("interact"):
		_try_interact()

func _try_interact() -> void:
	# Get all interactable objects (doors) currently inside the interaction range
	var overlapping_areas: Array[Area2D] = interaction_area.get_overlapping_areas()
	
	for area in overlapping_areas:
		# Check if the parent of the area has the interact receiver method
		if area.get_parent().has_method("interact"):
			area.get_parent().interact(self)

func take_damage(damage):
	change_health(-1 * damage)
	if health <= 0:
		health = 0
		death()

func death():
	show_game_over.rpc(player_type)

@rpc("any_peer", "call_local", "reliable")
func show_game_over(dead_player):
	var root = get_tree().root
	if root.has_node("GameOver"):
		return
	
	var screen := game_over_scene.instantiate()
	screen.name = "GameOver"
	root.add_child(screen)
	screen.set_dead_player(dead_player)
	get_tree().paused = true

func heal(heal_amount):
	change_health(heal_amount)

@rpc("any_peer", "call_remote", "reliable")
func sync_health(new_health: int):
	health = new_health
	health_changed.emit()

func change_health(amount: int):
	if not multiplayer.is_server():
		return
	
	health = clampi(health + amount, 0, max_health)
	health_changed.emit()
	rpc("sync_health", health)
