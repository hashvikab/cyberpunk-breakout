# master script for all player scripts
# code for movement, health, multiplayer authority, death, etc

class_name BasePlayer
extends CharacterBody2D

signal took_damage

@onready var interaction_area: Area2D = $interaction_area

var speed = 300.0
var health = 0.0

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func _ready() -> void:
	if is_multiplayer_authority():
		$Camera2D.enabled = true

func _physics_process(_delta: float) -> void:
	if not is_multiplayer_authority():
		return
	
	velocity = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") * speed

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
	health -= damage
	took_damage.emit()
	if health <= 0:
		health = 0
		death()

func death():
	pass
