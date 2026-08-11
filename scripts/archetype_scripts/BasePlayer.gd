# master script for all player scripts
# code for movement, health, multiplayer authority, death, etc

class_name BasePlayer
extends CharacterBody2D

var speed = 300.0
var health = 0

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func _ready() -> void:
	if is_multiplayer_authority():
		$Camera2D.enabled = true

func _physics_process(_delta: float) -> void:
	if not is_multiplayer_authority(): return
	
	velocity = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") * speed
	
	move_and_slide()

func take_damage(damage):
	health -= damage
	if health <= 0:
		death()

func death():
	pass
