# hacker archetype abilities code

extends BasePlayer

var max_health = 100 # initial health of the archetype

var enemy_stun_time = 2.0

@onready var stun_wave_scene = preload("res://scenes/player_ability_scenes/stun_wave.tscn")

func _ready():
	super._ready()
	health = max_health

func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if not is_multiplayer_authority():
		return
	
	if event.is_action_pressed("primary_ability"):
		print("pressed")
		AbilityManager.rpc("spawn_stun_wave", global_position, enemy_stun_time)
